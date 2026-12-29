"""Assemble a sandboxed Apple Silicon release from matching native + Dart inputs.

Only the Runner executable and its native resources are reused. Never copy an
old App.framework, configuration, data, code-signing identity or entitlements.
"""
from pathlib import Path
import json
import plistlib
import shutil
import subprocess
import sys
import tempfile


def run(*args):
    return subprocess.check_output(args)


def require(ok, message):
    if not ok:
        raise SystemExit(message)


bundle_id = 'app.subtrack.maclocal'
sys.path.insert(0, str(Path(__file__).resolve().parent))
from email_config import client_defines
if len(sys.argv) not in (4, 5):
    raise SystemExit('Pass native Contents directory, assembled frameworks and new .app path')
host, output, app = map(Path, sys.argv[1:4])
auth = client_defines(sys.argv[4] if len(sys.argv) == 5 else None, sync=True)
require(app.name == 'SubTrack.app' and not app.exists() and not app.is_symlink(),
        'Use a new SubTrack.app path')
flags = json.loads(Path(__file__).with_name('flags.json').read_text())
info = plistlib.loads((host / 'Info.plist').read_bytes())
require(info['CFBundleExecutable'] == 'subtrack' and info['NSMainNibFile'] == 'MainMenu',
        'Expected the standard macOS Runner')
info.update(CFBundleName='SubTrack', CFBundleDisplayName='SubTrack',
            CFBundleIdentifier=bundle_id,
            CFBundleShortVersionString=flags['APP_VERSION'],
            CFBundleVersion=flags['APP_BUILD_NUMBER'])
info.pop('CFBundleURLTypes', None)
info['FlutterDeepLinkingEnabled'] = False
if auth:
    info['CFBundleURLTypes'] = [dict(CFBundleURLName=bundle_id+'.email',
                                    CFBundleURLSchemes=['subtrack-maclocal'],CFBundleTypeRole='Editor')]
contents = app / 'Contents'
frameworks = contents / 'Frameworks'
frameworks.mkdir(parents=True)
(contents / 'MacOS').mkdir()
(contents / 'Info.plist').write_bytes(plistlib.dumps(info))
shutil.copyfile(host / 'PkgInfo', contents / 'PkgInfo')
shutil.copytree(host / 'Resources', contents / 'Resources', symlinks=True)
binary = contents / 'MacOS/subtrack'
source = host / 'MacOS/subtrack'
if run('lipo', '-archs', source).decode().strip() == 'arm64':
    shutil.copy2(source, binary)
else:
    run('lipo', source, '-thin', 'arm64', '-output', binary)
binary.chmod(0o755)
for path in ('App.framework', 'FlutterMacOS.framework', 'native_assets/objective_c.framework'):
    dest = frameworks / Path(path).name
    shutil.copytree(output / path, dest, symlinks=True,
                    ignore=shutil.ignore_patterns('_CodeSignature', 'Headers', 'Modules'))
    require(run('lipo', '-archs', dest / dest.stem).decode().strip() == 'arm64',
            'Architecture mismatch')
    run('codesign', '--force', '--sign', '-', '--timestamp=none', dest)

support = frameworks / 'SubTrackWindow.dylib'
shutil.copy2(output/support.name, support)
require(b'_STConfigureWindow' in run('nm','-gjU',support),'Missing window setup')
run('codesign','--force','--sign','-','--timestamp=none',support)

# Local ad hoc seal, no developer identity or timestamp server.
# Platform login pages (WKWebView) need the network client permission.
entitlements = {'com.apple.security.app-sandbox': True,
                'com.apple.security.network.client': True}
with tempfile.TemporaryDirectory() as tmp:
    seal = Path(tmp) / 'local.entitlements'
    seal.write_bytes(plistlib.dumps(entitlements))
    run('codesign', '--force', '--sign', '-', '--identifier', bundle_id,
        '--timestamp=none', '--entitlements', seal, app)

run('codesign', '--verify', '--strict', '--deep', app)
actual = plistlib.loads(run('codesign', '-d', '--entitlements', '-', '--xml', app))
require(actual == entitlements, 'Unexpected permissions')
dart = frameworks / 'App.framework'
code = (dart / 'App').read_bytes()
require(all(marker in code for marker in
            (bundle_id.encode(), b'subscriptions_mac', b'Network disabled in standalone build')),
        'Wrong application entrypoint')
require(b'https://chatgpt.com/#settings/Billing' in code and b'https://claude.ai/settings/billing' in code,
        'Missing fixed browser destinations')
if auth:
    require(all(value.encode() in code for value in auth.values()), 'Client configuration mismatch')
    require(all(token in code for token in [b'/auth/v1',b'code_challenge',b'sync:',
                                            b'subtrack-maclocal://auth-callback',b'app.subtrack.local/billing']),
            'Missing authentication or bill import')
assets = dart / 'Resources/flutter_assets'
native_assets = json.loads((assets / 'NativeAssetsManifest.json').read_text())
bindings = native_assets['native-assets']['macos_arm64'].values()
require(['system', 'libsqlite3.dylib'] in bindings, 'SQLite linkage missing')
require(['absolute', '@rpath/objective_c.framework/objective_c'] in bindings, 'Objective-C linkage missing')
require(len(json.loads((assets / 'assets/platforms.json').read_text())['platforms']) == 36,
        'Unexpected catalog')
for item in contents.rglob('*'):
    if item.is_symlink():
        require(item.resolve().is_relative_to(contents.resolve()), 'External framework link')
    if not item.is_file() or item.is_symlink():
        continue
    require(item.suffix not in {'.sqlite', '.db', '.env', '.p8', '.pem', '.p12', '.mobileprovision'},
            'Unexpected data or provisioning file')
    data = item.read_bytes().replace(b'your_project_ref.supabase.co', b'')
    if item.resolve() == (dart / 'App').resolve():
        for value in auth.values():
            data = data.replace(value.encode(), b'')
    # Supabase's api_key.dart contains the bare, NUL-terminated prefixes.
    # Only exempt these exact constants and the validation placeholder.
    data = data.replace(b'sb_publishable_REPLACE_ME\0', b'')
    data = data.replace(b'sb_publishable_\0', b'').replace(b'sb_secret_\0', b'')
    require(not any(pattern in data for pattern in (
        b'.supabase.co', b'sb_publishable_', b'sb_secret_', b'sync-simulation.sqlite',
        b'demo@example.invalid', b'app.subtrack.offlineReview', b'SubTrackLocalTrial',
        b'app.subtrack.loginpreview', b'app.subtrack.subtrack', b'offline-fixture')),
        'Unexpected project, sample or old identity in ' + item.name)
print('Verified SubTrack', info['CFBundleShortVersionString'], info['CFBundleVersion'], bundle_id)
print('arm64, sandbox, standard Runner, local SQLite, billing import, sign-in and cloud sync:', bool(auth))
