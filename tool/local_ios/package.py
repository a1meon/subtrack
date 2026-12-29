import os, shutil, plistlib, subprocess, zipfile
from pathlib import Path
r = Path(os.environ['R'])
out = Path(os.environ['OUT'])
app = out/'SubTrackLocal.app'
ipa = out/'SubTrack-Local-0.2.0-14-arm64-unsigned.ipa'
out.mkdir(mode=0o700)
app.mkdir()
f = app/'Frameworks'
f.mkdir()
p = plistlib.loads((r/'src/ios/Runner/Info.plist').read_bytes())
assert p['CFBundleIdentifier']=='app.subtrack.localtest.wvhqxs0e'
sdk = subprocess.check_output(['xcrun','--sdk','iphoneos','--show-sdk-version'],text=True).strip()
p.update(DTPlatformName='iphoneos',DTPlatformVersion=sdk,DTSDKName='iphoneos'+sdk)
(app/'Info.plist').write_bytes(plistlib.dumps(p,fmt=plistlib.FMT_BINARY))
for scale in (2,3):
    shutil.copyfile(r/f'host/AppIcon.appiconset/Icon-App-60x60@{scale}x.png',app/f'AppIcon60x60@{scale}x.png')
shutil.copyfile(r/'host/SubTrackLocal',app/'SubTrackLocal')
shutil.copyfile(r/'host/PrivacyInfo.xcprivacy',app/'PrivacyInfo.xcprivacy')
for src in [r/'output/Flutter.framework',r/'output/App.framework',r/'output/native_assets/objective_c.framework']:
    dst = f/src.name
    shutil.copytree(src,dst,ignore=shutil.ignore_patterns('Headers','Modules','_CodeSignature','*.dSYM','*.private.swiftinterface'))
    exe = dst/src.stem
    info = subprocess.run(['codesign','-dvv',exe],capture_output=True).stderr
    if b'Signature=adhoc' in info:
        subprocess.run(['codesign','--remove-signature',exe],check=True)
    else:
        assert b'not signed at all' in info
for x in [app,*app.rglob('*')]:
    x.chmod(0o755 if x.is_dir() or x.name in {'App','Flutter','SubTrackLocal','objective_c'} else 0o644)
with zipfile.ZipFile(ipa,'x',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
    for item in sorted(app.rglob('*')):
        if item.is_file():
            z.write(item,'Payload/'+str(item.relative_to(out)))
print(ipa,ipa.stat().st_size)
