#!/bin/bash
# Run inside a source-only build directory with an already resolved Flutter SDK.
set -euo pipefail
target="${1:?pass a new, absolute output directory}"
[[ "$target" == /* && ! -e "$target" ]] || exit 1
defines=$(python3 -IB - "${2:-}" <<'PY'
import base64, json, sys
from pathlib import Path
sys.path.insert(0, str(Path('tool/mac_standalone').resolve()))
from email_config import client_defines
values = json.loads(Path("tool/mac_standalone/flags.json").read_text())
expected = {'SUBTRACK_MAC_STANDALONE', 'SUBTRACK_MAC_WINDOW', 'APP_VERSION', 'APP_BUILD_NUMBER',
            'UPDATE_SOURCE_CNB', 'UPDATE_SOURCE_GITEE', 'UPDATE_SOURCE_GITEE_API_LATEST',
            'UPDATE_SOURCE_GITHUB'}
if set(values) != expected or values['SUBTRACK_MAC_WINDOW'] != 'true' or values['SUBTRACK_MAC_STANDALONE'] != 'true':
    raise SystemExit('Unexpected build configuration')
if any(v for k, v in values.items() if k.startswith('UPDATE_SOURCE_')):
    raise SystemExit('Update sources must be disabled')
values.update(client_defines(sys.argv[1], sync=True))
print(','.join(base64.b64encode(f'{k}={v}'.encode()).decode() for k,v in values.items()))
PY
)
engine="$FLUTTER_ROOT/bin/cache/artifacts/engine/darwin-x64-release/FlutterMacOS.xcframework/macos-arm64_x86_64"
mkdir -p "$target"
if [[ -d "$engine/dSYMs/FlutterMacOS.framework.dSYM" ]]; then
  /bin/cp -cRp "$engine/dSYMs/FlutterMacOS.framework.dSYM" "$target/"
fi
flutter --no-version-check --suppress-analytics assemble \
  --output="$target/" -dTargetPlatform=darwin -dTargetFile=lib/main.dart \
  -dBuildMode=release -dConfiguration=Release -dDarwinArchs=arm64 \
  -dSdkRoot="$SDKROOT" -dTreeShakeIcons=false -dTrackWidgetCreation=false \
  -dDartObfuscation=false -dAction=build -dSrcRoot="$PWD/macos" \
  --DartDefines="$defines" release_macos_bundle_flutter_assets

engine="$FLUTTER_ROOT/bin/cache/artifacts/engine/darwin-x64-release/FlutterMacOS.xcframework/macos-arm64_x86_64"
xcrun --sdk macosx clang -arch arm64 -mmacosx-version-min=12.0 -dynamiclib -Oz -fobjc-arc \
  -F"$engine" -framework FlutterMacOS -framework Cocoa -framework Vision \
  -install_name @rpath/SubTrackWindow.dylib tool/mac_standalone/window.m -o "$target/SubTrackWindow.dylib"
