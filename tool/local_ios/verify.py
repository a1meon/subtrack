import hashlib, json, os, plistlib, re, stat, subprocess, zipfile, struct
from pathlib import Path
out=Path(os.environ['OUT'])
app=out/'SubTrackLocal.app'
ipa=out/'SubTrack-Local-0.2.0-14-arm64-unsigned.ipa'
def execute(*args):
    return subprocess.check_output(args,text=True)
p=plistlib.loads((app/'Info.plist').read_bytes())
assert p['CFBundleIdentifier']=='app.subtrack.localtest.wvhqxs0e'
assert p['CFBundleExecutable']=='SubTrackLocal'
assert p['CFBundleSupportedPlatforms']==['iPhoneOS'] and p['UIDeviceFamily']==[1]
assert p['MinimumOSVersion']=='17.0'
assert p['CFBundleShortVersionString']=='0.2.0' and p['CFBundleVersion']=='14'
assert not p['FlutterDeepLinkingEnabled'] and 'UIBackgroundModes' not in p
assert [e['CFBundleURLSchemes'] for e in p['CFBundleURLTypes']]==[['subtrack-ioslocal']]
scene=p['UIApplicationSceneManifest']['UISceneConfigurations']['UIWindowSceneSessionRoleApplication'][0]['UISceneDelegateClassName']
assert scene=='OfflineSceneDelegate'
print(p['CFBundleDisplayName'],p['CFBundleIdentifier'],'iPhoneOS 17+, 0.2.0 (14), dedicated email callback, no background modes')
for s in [2,3]:
    assert struct.unpack('>II',(app/f'AppIcon60x60@{s}x.png').read_bytes()[16:24])==(60*s,60*s)
files={c for c in app.rglob('*') if c.is_file()}
assert not any(c.is_symlink() for c in app.rglob('*'))
assert not [x for x in files if any(k in str(x) for k in ['.mobileprovision','CodeResources','_CodeSignature','.sqlite','.db','.env','.entitlements','.local.json','.keychain','.p12','.p8','.pem','.cer','/config/','.dSYM'])]
with zipfile.ZipFile(ipa) as z:
    assert not z.testzip()
    assert len(z.namelist())==len(files) and set(z.namelist())=={'Payload/'+str(x.relative_to(out)) for x in files}
    for x in files:
        name='Payload/'+str(x.relative_to(out))
        assert z.read(name)==x.read_bytes()
        assert stat.S_IMODE(z.getinfo(name).external_attr>>16)==stat.S_IMODE(x.stat().st_mode)
    print('ZIP CRC + byte equality + permissions OK;',len(files),'files; no embedded profiles, signature resources, databases or local config files')
a=app/'Frameworks'
executables={app/'SubTrackLocal',*(a/(name+'.framework')/name for name in ['App','Flutter','objective_c'])}
assert {x for x in files if x.read_bytes()[:4].hex() in {'cffaedfe','cafebabe','cafebabf','feedfacf','cefaedfe','bebafeca'}} == executables
for x in sorted(executables):
    assert plistlib.loads((x.parent/'Info.plist').read_bytes())['CFBundleExecutable']==x.name
    assert os.access(x,os.X_OK)
    build=execute('xcrun','vtool','-show-build',x)
    assert re.search(r'platform IOS\s',build),x
    assert execute('lipo','-archs',x).strip()=='arm64'
    assert 'LC_CODE_SIGNATURE' not in execute('otool','-l',x)
    sig=subprocess.run(['codesign','-dvv',x],capture_output=True)
    assert sig.returncode!=0 and b'not signed at all' in sig.stderr,x
    refs=[l.split(' (')[0].strip() for l in execute('otool','-L',x).splitlines()[1:]]
    for ref in refs:
        if ref.startswith('@rpath/'):
            assert a/ref[7:] in executables
        else:
            assert ref.startswith(('/System/Library/','/usr/lib/')),ref
    print(x.name,'iOS device arm64, unsigned, library references OK')
host=app/'SubTrackLocal'
assert b'FlutterLocalNotificationsPlugin' in host.read_bytes() and (app/'PrivacyInfo.xcprivacy').is_file()
assert '@rpath/Flutter.framework/Flutter' in execute('otool','-L',host)
assert '@executable_path/Frameworks' in execute('otool','-l',host)
assert all(name in host.read_bytes() for name in [b'OfflineSceneDelegate',b'OfflineAppDelegate',b'FlutterViewController'])
assert (a/'Flutter.framework/icudtl.dat').is_file()
assets=a/'App.framework/flutter_assets'
assetsManifest=json.loads((assets/'NativeAssetsManifest.json').read_text())['native-assets']['ios_arm64']
assert ['absolute','@rpath/objective_c.framework/objective_c'] in assetsManifest.values()
assert len(json.loads((assets/'assets/platforms.json').read_text())['platforms'])==36
code=(a/'App.framework/App').read_bytes()
for s in [b'subscriptions-local.sqlite',b'Network disabled in standalone build',b'code_challenge',b'grant_type=pkce',b'subtrack-ioslocal://auth-callback',b'app.subtrack.localtest/storage',b'SubTrackLocalTrial',b'app.subtrack.local/billing',b'https://chatgpt.com/#settings/Billing']:
    assert s in code, s
for s in [b'app.subtrack.localtest/storage',b'SubTrackLocalTrial',p['CFBundleIdentifier'].encode()]:
    assert s in host.read_bytes()
engine = a/'Flutter.framework/Flutter'
imports = {s for s in execute('nm','-gju',host).splitlines() if 'Flutter' in s}
assert imports and imports.issubset(execute('nm','-gjU',engine).splitlines())
symbols = set(execute('nm','-gjU',a/'App.framework/App').splitlines())
assert {'_kDartSnapshotData','_kDartSnapshotText'} <= symbols
assert b'libsqlite3' in subprocess.check_output(['otool','-L',host])
assert 'libsqlite3.dylib' in str(assetsManifest)
assert all(s in host.read_bytes() for s in [b'app.subtrack/deep_link',b'app.subtrack.local/email',b'app.subtrack.local/billing',b'subtrack-ioslocal'])
assert not any(s in code for s in [b'demo@example.invalid', b'sync-simulation.sqlite'])
public=json.loads((Path(os.environ['R'])/'public-check.json').read_text())
assert set(public)=={'SUBTRACK_MAC_AUTH_ORIGIN','SUBTRACK_MAC_AUTH_PUBLIC_KEY'}
assert all(val.encode() in code for val in public.values())
assert b'offline-fixture' not in code and b'https://sync.invalid' not in code
for x in files:
    blob=x.read_bytes().replace(b'your_project_ref.supabase.co',b'').replace(b'sb_publishable_REPLACE_ME',b'')
    if x==a/'App.framework/App':
        for val in public.values(): blob=blob.replace(val.encode(),b'')
    blob=blob.replace(b'sb_publishable_\0',b'').replace(b'sb_secret_\0',b'')
    assert not any(pat in blob for pat in [b'.supabase.co',b'sb_publishable_',b'sb_secret_',b'app.subtrack.subtrack',b'app.subtrack.loginpreview',b'/Projects/subtrack/']),x.name
print('Standalone, local SQLite, login-only client, 36 platforms, no production IDs or additional configuration: OK')
sha=hashlib.sha256(ipa.read_bytes()).hexdigest()
print(sha,ipa.name,ipa.stat().st_size,'bytes')
(out/'SHA256.txt').write_text(sha+'  '+ipa.name+'\n')
