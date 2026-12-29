"""Assemble and verify a local iPhone build without provisioning or installing."""
import base64
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from urllib.parse import unquote, urlparse

TOOL = Path(__file__).resolve().parent
SOURCE = TOOL.parents[1]
MIB = 1024**2


def free_mb(folder):
    return shutil.disk_usage(folder).free // MIB


def stage(root):
    src = root / 'src'
    src.mkdir()
    for name in ('home', 'tmp', 'host'):
        (root / name).mkdir()
    for folder in ('lib', 'assets', 'rules'):
        shutil.copytree(SOURCE / folder, src / folder,
                        ignore=shutil.ignore_patterns('.DS_Store'))
    # Use the existing resolved package graph. Never run a dependency installer.
    (src / '.dart_tool').mkdir()
    for name in ('package_config.json', 'package_graph.json'):
        shutil.copyfile(SOURCE / '.dart_tool' / name, src / '.dart_tool' / name)
    for plugin in ('session_webview', 'system_proxy', 'system_time_events', 'updater_platform'):
        rel = Path('plugins', plugin)
        shutil.copytree(SOURCE / rel / 'lib', src / rel / 'lib')
        shutil.copyfile(SOURCE / rel / 'pubspec.yaml', src / rel / 'pubspec.yaml')
    for name in ('pubspec.lock', 'build.yaml', 'analysis_options.yaml'):
        shutil.copyfile(SOURCE / name, src / name)
    pubspec = (SOURCE / 'pubspec.yaml').read_text()
    if '\nhooks:' not in pubspec:
        pubspec += '\nhooks:\n  user_defines:\n    sqlite3:\n      source: system\n'
    if 'source: system' not in pubspec:
        raise SystemExit('SQLite must use the system library')
    (src / 'pubspec.yaml').write_text(pubspec)
    for folder in ('Runner', 'Flutter'):
        (src / 'ios' / folder).mkdir(parents=True)
    metadata = 'ios/Flutter/AppFrameworkInfo.plist'
    shutil.copyfile(SOURCE / metadata, src / metadata)
    shutil.copyfile(TOOL / 'Info.plist', src / 'ios/Runner/Info.plist')
    shutil.copyfile(TOOL / 'main.m', root / 'host/main.m')
    shutil.copytree(SOURCE / 'ios/Runner/Assets.xcassets/AppIcon.appiconset',
                    root / 'host/AppIcon.appiconset')
    shutil.copyfile(TOOL / 'BillingPaste.h', root / 'host/BillingPaste.h')
    for script in ('package.py', 'verify.py'):
        shutil.copyfile(TOOL / script, root / script)
    return src


def main():
    if sys.platform != 'darwin' or len(sys.argv) != 3:
        raise SystemExit('Usage on Mac: python3 -IB tool/local_ios/build.py NEW_OUTPUT_DIR PUBLIC_CONFIG')
    os.umask(0o077)
    out = Path(sys.argv[1]).expanduser().absolute()
    if out.exists() or out.is_symlink() or not out.parent.is_dir():
        raise SystemExit('Choose a new folder in an existing local directory')
    if min(free_mb('/private/tmp'), free_mb(out.parent)) < 1250:
        raise SystemExit('Insufficient free space. Nothing removed.')
    flags = json.loads((TOOL / 'local-flags.json').read_text())
    if flags != {"SUBTRACK_PHONE_STANDALONE":"true","SUBTRACK_LOCAL_TRIAL":"true","SUBTRACK_FAKE_DATA":"true","APP_VERSION":"0.2.0","APP_BUILD_NUMBER":"14","UPDATE_SOURCE_CNB":"","UPDATE_SOURCE_GITEE":"","UPDATE_SOURCE_GITEE_API_LATEST":"","UPDATE_SOURCE_GITHUB":""}:
        raise SystemExit('Unexpected build configuration')
    sys.path.insert(0,str(TOOL.parent/'mac_standalone'))
    from email_config import client_defines
    public=client_defines(sys.argv[2])
    if not public:
        raise SystemExit('Email configuration required')
    flags.update(public)
    defines = ','.join(base64.b64encode(f'{k}={v}'.encode()).decode() for k, v in flags.items())
    packages = json.loads((SOURCE / '.dart_tool/package_config.json').read_text())['packages']
    uri = next(p['rootUri'] for p in packages if p['name'] == 'flutter')
    flutter = Path(unquote(urlparse(uri).path)).parents[1]
    frameworks = flutter / 'bin/cache/artifacts/engine/ios-release/Flutter.xcframework/ios-arm64'
    if not (frameworks / 'Flutter.framework/Flutter').is_file():
        raise SystemExit('No cached iOS release engine')
    notificationUri=next(p['rootUri'] for p in packages if p['name']=='flutter_local_notifications')
    notifications=Path(unquote(urlparse(notificationUri).path))/'ios/flutter_local_notifications/Sources/flutter_local_notifications'
    if not (notifications/'FlutterLocalNotificationsPlugin.m').is_file():
        raise SystemExit('Missing resolved notifications plugin. No installation attempted.')
    root = Path(tempfile.mkdtemp(prefix='subtrack-local-', dir='/private/tmp'))
    print('Isolated staging', root, flush=True)
    src = stage(root)
    (root/'public-check.json').write_text(json.dumps(public))
    (root/'output').mkdir()
    dsym=frameworks/'dSYMs/Flutter.framework.dSYM'
    if dsym.is_dir():
        # APFS clone of the cached symbols. Neither the SDK nor its permissions change.
        subprocess.run(['/bin/cp','-cRp',dsym,root/'output'],check=True)
    # Compile from the curated copy without access to the live project or iPhone.
    restricted = [SOURCE, Path.home()/'Library/Keychains',Path.home()/'Library/MobileDevice',
                  Path.home()/'Library/Developer/CoreSimulator/Devices',
                  Path.home()/'Library/Developer/Xcode/UserData',
                  Path.home()/'Library/Accounts',
                  Path.home()/'Library/Containers/app.subtrack.maclocal', Path.home()/'Library/Containers/app.subtrack.subtrack']
    policy = '(version 1) (allow default) (deny network-outbound (remote ip "*:*"))\n'
    for folder in restricted:
        policy += f'(deny file-read* file-write* (subpath {json.dumps(str(folder))}))\n'
    env = dict(HOME=str(root/'home'), TMPDIR=str(root/'tmp')+'/', R=str(root), OUT=str(out),
               USER=os.getenv('USER','local'), LOGNAME=os.getenv('USER','local'),
               PATH=f'{flutter}/bin:/usr/bin:/bin:/usr/sbin:/sbin', SHELL='/bin/bash',
               FLUTTER_ROOT=str(flutter), PUB_CACHE=str(Path.home()/'.pub-cache'),
               LANG='en_US.UTF-8', CI='true', GIT_TERMINAL_PROMPT='0',
               FLUTTER_SUPPRESS_ANALYTICS='true', DART_SUPPRESS_ANALYTICS='true',
               SDKROOT=subprocess.check_output(['xcrun','--sdk','macosx','--show-sdk-path'],text=True).strip())
    ios = subprocess.check_output(['xcrun','--sdk','iphoneos','--show-sdk-path'],text=True).strip()
    minimum = free_mb(root)
    def run(*cmd):
        nonlocal minimum
        p = subprocess.Popen(['/usr/bin/sandbox-exec','-p',policy,'/usr/bin/arch','-arm64',*cmd],
                             env=env, cwd=src, stdin=subprocess.DEVNULL, start_new_session=True)
        try:
            while p.poll() is None:
                minimum = min(minimum,free_mb(root),free_mb(out.parent))
                if minimum < 800:
                    raise SystemExit('Storage guard stopped the build. No user files removed.')
                time.sleep(.25)
        finally:
            if p.poll() is None:
                os.killpg(p.pid,signal.SIGTERM)
                try:
                    p.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    os.killpg(p.pid,signal.SIGKILL)
                    p.wait()
        if p.returncode:
            raise SystemExit(f'{cmd[0]} exited with {p.returncode}')
    run('xcrun','--sdk','iphoneos','clang','-target','arm64-apple-ios17.0','-isysroot',ios,
        '-fobjc-arc','-Oz',f'-F{frameworks}','-lsqlite3','-framework','UIKit','-framework','Foundation',
        '-framework','Vision','-framework','Flutter','-Wl,-rpath,@executable_path/Frameworks','-Wl,-no_adhoc_codesign',
        '-framework','UserNotifications','-framework','CoreGraphics', '-framework','CoreFoundation',
        '-I',notifications/'include',*sorted(notifications.glob('*.m')),
        root/'host/main.m','-o',root/'host/SubTrackLocal')
    shutil.copyfile(notifications/'PrivacyInfo.xcprivacy',root/'host/PrivacyInfo.xcprivacy')
    run('flutter','--no-version-check','--suppress-analytics','assemble',f'--output={root}/output/',
        '-dTargetPlatform=ios','-dTargetFile=lib/main_local.dart','-dBuildMode=release',
        '-dConfiguration=Release','-dIosArchs=arm64',f'-dSdkRoot={ios}',f'-dSrcRoot={src}/ios',
        '-dAction=build','-dTreeShakeIcons=false','-dTrackWidgetCreation=false','-dDartObfuscation=false',
        f'--DartDefines={defines}','release_ios_bundle_flutter_assets')
    for script in ('package.py','verify.py'):
        run('/usr/bin/python3','-IB',root/script)
    print('Minimum free MiB',minimum)
    # Only the temporary tree made by this invocation.
    shutil.rmtree(root)


if __name__ == '__main__':
    main()
