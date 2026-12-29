"""Offline tests with synthetic inputs and a mocked Flutter process."""

import base64
import contextlib
import importlib.util
import io
import json
import plistlib
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("build_local", Path(__file__).with_name("build-local.py"))
build = importlib.util.module_from_spec(spec)
spec.loader.exec_module(build)
VERSION = ["--build-name", "0.2.0", "--build-number", "7"]
CLIENT = {
    "SUPABASE_URL": "https://synthetictestfixture.supabase.co",
    "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_" + "test" * 8,
}


class LocalBuildTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.config = self.root / "test.json"
        self.sync = ["--sync-config", str(self.config)]
        self.config.write_text(json.dumps(CLIENT))
        self.log = io.StringIO()
        root = patch.object(build, "ROOT", self.root)
        root.start()
        self.addCleanup(root.stop)
        flutter = patch.object(build.subprocess, "run")
        self.run_flutter = flutter.start()
        self.addCleanup(flutter.stop)
        self.run_flutter.return_value.returncode = 0
        for platform in ("macos", "ios"):
            project = self.root / platform
            self.plist(project / "Runner/Info.plist", "$(PRODUCT_BUNDLE_IDENTIFIER)")
            pbx = project / "Runner.xcodeproj/project.pbxproj"
            pbx.parent.mkdir()
            pbx.write_text("PRODUCT_BUNDLE_IDENTIFIER = app.subtrack.subtrack.RunnerTests;\n")
            settings = project / "Runner/Configs/AppInfo.xcconfig" if platform == "macos" else pbx
            settings.parent.mkdir(exist_ok=True)
            with settings.open("a") as f:
                f.write("PRODUCT_BUNDLE_IDENTIFIER = app.subtrack.subtrack;\n")

    def plist(self, path, bundle_id, scheme="subtrack"):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(plistlib.dumps({
            "CFBundleIdentifier": bundle_id,
            "CFBundleURLTypes": [{"CFBundleURLSchemes": [scheme]}],
            "CFBundleShortVersionString": "0.2.0", "CFBundleVersion": "7",
        }))

    def product(self, target, fields=CLIENT):
        bundle = self.root / "build" / build.TARGETS[target][1]
        self.plist(bundle / "Info.plist", build.BUNDLE_ID)
        filename = "flutter_assets/kernel_blob.bin" if target == "simulator" else "App"
        binary = bundle / "Frameworks/App.framework" / filename
        binary.parent.mkdir(parents=True, exist_ok=True)
        binary.write_bytes(json.dumps(fields).encode())
        return bundle

    def invoke(self, *args):
        with contextlib.redirect_stdout(self.log), contextlib.redirect_stderr(self.log):
            build.main([*args, *VERSION])

    def test_sync_targets_and_version(self):
        public = base64.b64encode(bytes(range(32))).decode()
        self.config.write_text(json.dumps({**CLIENT, "RULE_PUBLIC_KEY": "",
                                           "APP_UPDATE_PUBLIC_KEY": public}))

        def inspect(command, **kwargs):
            self.assertEqual(command[0], "flutter")
            self.assertIn("build", command)
            self.assertNotIn("run", command)
            self.assertIn("--no-pub", command)
            self.assertIn("--build-name=0.2.0", command)
            self.assertIn("--build-number=7", command)
            self.assertIn("--dart-define=APP_VERSION=0.2.0", command)
            self.assertIn("--dart-define=APP_BUILD_NUMBER=7", command)
            self.assertNotIn(CLIENT["SUPABASE_PUBLISHABLE_KEY"], " ".join(command))
            path = next(s.split("=", 1)[1] for s in command if s.startswith("--dart-define-from-file="))
            self.snapshot = Path(path)
            self.assertEqual(json.loads(self.snapshot.read_text()), {**CLIENT, "APP_UPDATE_PUBLIC_KEY": public})
            return self.run_flutter.return_value

        self.run_flutter.side_effect = inspect
        for target in ("macos", "ios", "simulator"):
            with self.subTest(target=target):
                self.product(target)
                self.invoke(target, *self.sync)
                command = self.run_flutter.call_args.args[0]
                self.assertEqual("--no-codesign" in command, target != "macos")
                self.assertEqual("--simulator" in command, target == "simulator")
                self.assertFalse(self.snapshot.exists())
        for value in CLIENT.values():
            self.assertNotIn(value, self.log.getvalue())

    def test_local_build_never_loads_config(self):
        self.product("macos", {})
        with patch.object(build, "read_config", side_effect=AssertionError):
            self.invoke("macos", "--local-only")
        self.assertNotIn("--dart-define-from-file", " ".join(self.run_flutter.call_args.args[0]))

    def test_explicit_mode_and_missing_config(self):
        self.config.unlink()
        for mode in ([], self.sync, ["--local-only", *self.sync]):
            with self.assertRaises(SystemExit):
                self.invoke("macos", *mode)
        self.run_flutter.assert_not_called()

    def test_flutter_failure_removes_snapshot_and_rejects_stale_product(self):
        self.product("macos")
        self.run_flutter.return_value.returncode = 1
        with self.assertRaises(SystemExit):
            self.invoke("macos", *self.sync)
        command = self.run_flutter.call_args.args[0]
        snapshot = next(s.split("=", 1)[1] for s in command if s.startswith("--dart-define-from-file="))
        self.assertFalse(Path(snapshot).exists())
        self.assertNotIn("已构建", self.log.getvalue())

    def test_bad_configuration_fails_before_flutter_without_echoing_values(self):
        for fields in [
            {}, {"SUPABASE_URL": "https://YOUR_PROJECT_REF.supabase.co"},
            {"SUPABASE_PUBLISHABLE_KEY": "sb_publishable_REPLACE_ME"},
            {"SUPABASE_PUBLISHABLE_KEY": "sb_secret_do_not_echo"},
            {"SUPABASE_SERVICE_ROLE_KEY": "do_not_echo"}, {"DEMO": "rich"},
            {"SUBTRACK_FAKE_DATA": "true"}, {"RULE_PUBLIC_KEY": "PRIVATE KEY do_not_echo"},
        ]:
            self.config.write_text(json.dumps({**CLIENT, **fields} if fields else {}))
            with self.assertRaises(SystemExit):
                self.invoke("ios", *self.sync)
        self.run_flutter.assert_not_called()
        self.assertNotIn("do_not_echo", self.log.getvalue())

    def test_bad_identity_or_missing_callback_prevents_build(self):
        (self.root / "macos/Runner/Configs/AppInfo.xcconfig").write_text(
            "PRODUCT_BUNDLE_IDENTIFIER = app.subtrack.loginpreview")
        self.plist(self.root / "ios/Runner/Info.plist", "$(PRODUCT_BUNDLE_IDENTIFIER)", "other")
        for target in ("macos", "ios", "simulator"):
            with self.assertRaises(SystemExit):
                self.invoke(target, *self.sync)
        self.run_flutter.assert_not_called()

    def test_rejects_mismatched_products_even_if_flutter_succeeds(self):
        bundle = self.product("ios", {})
        for bundle_id, scheme in [(build.BUNDLE_ID, "subtrack"), ("wrong", "subtrack"),
                                  (build.BUNDLE_ID, "other")]:
            self.plist(bundle / "Info.plist", bundle_id, scheme)
            with self.assertRaises(SystemExit):
                self.invoke("ios", *self.sync)
        self.assertEqual(self.run_flutter.call_count, 3)


if __name__ == "__main__":
    unittest.main()
