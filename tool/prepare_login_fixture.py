"""Stage the offline WKWebView smoke test in a new disposable project.

From the repo root, run python3 tool/prepare_login_fixture.py. In its printed
directory run flutter pub get --offline, then flutter build macos --debug
--target=tool/login_fixture.dart or flutter build ios --simulator --no-codesign
--debug --target=tool/login_fixture.dart. Launch that build only. Look for
OFFLINE_CHECK and OFFLINE_EVENT in the test app console and inspect the banner.
The fixture never presses the external browser action or submits forms.
"""
from pathlib import Path
import plistlib
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
target = Path(tempfile.mkdtemp(prefix="subtrack-offline-"))
paths = subprocess.check_output(["git", "ls-files", "-z"], cwd=root).split(b"\0")
for name in filter(None, paths):
    path = Path(name.decode("utf-8"))
    if path.parts[0] not in {
        "lib", "assets", "ios", "macos", "plugins", "rules",
        "pubspec.yaml", "pubspec.lock", "analysis_options.yaml",
    }:
        continue
    (target / path.parent).mkdir(parents=True, exist_ok=True)
    shutil.copy2(root / path, target / path)

(target / "tool").mkdir()
shutil.copy2(root / "tool/login_fixture.dart", target / "tool")
for platform in ("macos", "ios"):
    info = target / platform / "Runner/Info.plist"
    plist = plistlib.loads(info.read_bytes())
    plist.pop("CFBundleURLTypes", None)
    info.write_bytes(plistlib.dumps(plist))


def replace(path, old, new, *, multiple=False):
    text = path.read_text()
    if old not in text or (not multiple and text.count(old) != 1):
        raise ValueError(f"Check fixture insertion point in {path.name}")
    path.write_text(text.replace(old, new))


for project in ("macos/Runner/Configs/AppInfo.xcconfig", "ios/Runner.xcodeproj/project.pbxproj"):
    replace(target / project, "app.subtrack.subtrack", "app.subtrack.loginfixture", multiple=True)

swift = target / "plugins/session_webview/darwin/session_webview/Sources/session_webview/LoginWebView.swift"
html = (root / "tool/login_fixture.html").read_text()
replace(swift, "webView.load(URLRequest(url: initialURL))",
        'webView.loadHTMLString(#"""\n' + html + '\n"""#, baseURL: initialURL)')
replace(swift, '    reportStatus("loaded")',
        '    reportStatus("loaded")\n    if page === webView { Task { await self.runOfflineFixture() } }')
with swift.open("a") as output:
    output.write("\n" + (root / "tool/login_fixture.swift").read_text())

view = target / "lib/features/reader/view/login_view.dart"
replace(view, "  void _onStatus(String status) {",
        '  void _onStatus(String status) {\n    debugPrint("OFFLINE_EVENT $status");')
replace(view, "    setState(() => _notice = '内嵌网页",
        '    debugPrint("OFFLINE_EVENT $name denied");\n' +
        "    setState(() => _notice = '内嵌网页")
print(target)
