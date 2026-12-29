"""Build only. Never discover credentials, install an app, or run release tooling."""

import argparse
import base64
import json
import plistlib
import re
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUNDLE_ID = "app.subtrack.subtrack"
PUBLIC_KEYS = {"APP_UPDATE_PUBLIC_KEY", "RULE_PUBLIC_KEY"}
TARGETS = {
    "macos": (["macos", "--release"], "macos/Build/Products/Release/subtrack.app/Contents"),
    "ios": (["ios", "--release", "--no-codesign"], "ios/iphoneos/Runner.app"),
    "simulator": (["ios", "--simulator", "--debug", "--no-codesign"], "ios/iphonesimulator/Runner.app"),
}


def unique_fields(pairs):
    fields = dict(pairs)
    if len(fields) != len(pairs):
        raise ValueError("配置字段重复")
    return fields


def read_config(path):
    try:
        data = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_fields)
    except (OSError, ValueError):
        raise ValueError("无法读取同步配置，请检查文件是否存在且为有效 JSON") from None
    allowed = PUBLIC_KEYS | {"SUPABASE_URL", "SUPABASE_PUBLISHABLE_KEY"}
    if (not isinstance(data, dict) or data.keys() - allowed
            or not all(isinstance(v, str) for v in data.values())):
        raise ValueError("仅允许客户端同步配置和可选的验签公钥")
    url = data.get("SUPABASE_URL", "")
    key = data.get("SUPABASE_PUBLISHABLE_KEY", "")
    if not re.fullmatch(r"https://[a-z0-9]+\.supabase\.co/?", url):
        raise ValueError("请填写有效的 Supabase 项目 HTTPS 地址")
    if not re.fullmatch(r"sb_publishable_[A-Za-z0-9_-]{20,}", key):
        raise ValueError("请填写客户端 publishable key")
    for field in PUBLIC_KEYS:
        value = data.get(field)
        if not value:
            data.pop(field, None)  # Preserve AppEnv's built-in verification keys.
        elif not re.fullmatch(r"[A-Za-z0-9+/]{43}=", value) or len(base64.b64decode(value)) != 32:
            raise ValueError("验签公钥须为 Base64 编码的 32 字节公钥")
    return data


def check_plist(path, expected_id):
    info = plistlib.loads(path.read_bytes())
    if info.get("CFBundleIdentifier") != expected_id:
        raise ValueError("应用标识与原应用不匹配")
    callbacks = info.get("CFBundleURLTypes")
    if not isinstance(callbacks, list) or not any(
        isinstance(item, dict) and isinstance(item.get("CFBundleURLSchemes"), list)
        and "subtrack" in item["CFBundleURLSchemes"] for item in callbacks
    ):
        raise ValueError("未注册 SubTrack 登录回调")
    return info


def check_project(target):
    platform = ROOT / ("macos" if target == "macos" else "ios")
    check_plist(platform / "Runner/Info.plist", "$(PRODUCT_BUNDLE_IDENTIFIER)")
    settings = (platform / "Runner.xcodeproj/project.pbxproj").read_text()
    if target == "macos":
        settings += "\n" + (platform / "Runner/Configs/AppInfo.xcconfig").read_text()
    ids = set(re.findall(r"^\s*PRODUCT_BUNDLE_IDENTIFIER\s*=\s*([^;\s]+)", settings, re.M))
    if ids - {BUNDLE_ID + ".RunnerTests"} != {BUNDLE_ID}:
        raise ValueError("工程标识与原应用不匹配")


def check_product(args, config):
    bundle = ROOT / "build" / TARGETS[args.target][1]
    info = check_plist(bundle / "Info.plist", BUNDLE_ID)
    if (info.get("CFBundleShortVersionString") != args.build_name
            or info.get("CFBundleVersion") != args.build_number):
        raise ValueError("产物版本与本次构建不一致")
    if config:
        framework = bundle / "Frameworks/App.framework"
        binary = "flutter_assets/kernel_blob.bin" if args.target == "simulator" else "App"
        compiled = (framework / binary).read_bytes()
        if any(config[k].encode() not in compiled for k in ("SUPABASE_URL", "SUPABASE_PUBLISHABLE_KEY")):
            raise ValueError("产物缺少指定的同步配置")


def main(argv=None):
    parser = argparse.ArgumentParser(description="本地构建 SubTrack，不安装或发布", allow_abbrev=False)
    parser.add_argument("target", choices=TARGETS)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--sync-config", type=Path, metavar="FILE", help="显式指定客户端 JSON")
    mode.add_argument("--local-only", action="store_true", help="仅本地，不读取同步配置")
    parser.add_argument("--build-name", required=True, metavar="X.Y.Z")
    parser.add_argument("--build-number", required=True, metavar="N")
    args = parser.parse_args(argv)
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", args.build_name):
        parser.error("版本格式须为 X.Y.Z")
    if not re.fullmatch(r"[1-9][0-9]*", args.build_number):
        parser.error("构建号须为正整数")

    command = [
        "flutter", "--no-version-check", "--suppress-analytics", "build",
        *TARGETS[args.target][0], "--no-pub",
        f"--build-name={args.build_name}", f"--build-number={args.build_number}",
        f"--dart-define=APP_VERSION={args.build_name}",
        f"--dart-define=APP_BUILD_NUMBER={args.build_number}",
    ]
    try:
        config = {} if args.local_only else read_config(args.sync_config)
        check_project(args.target)
        with tempfile.TemporaryDirectory() as directory:
            if config:
                # Pass a validated snapshot, never the input file or raw values on argv.
                snapshot = Path(directory) / "client.json"
                snapshot.write_text(json.dumps(config), encoding="utf-8")
                command.append(f"--dart-define-from-file={snapshot}")
            result = subprocess.run(
                command, cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
            )
            if result.returncode:
                parser.error(f"Flutter 构建失败（退出码 {result.returncode}），检查本地依赖及工具链")
        check_product(args, config)
    except (OSError, plistlib.InvalidFileException):
        parser.error("请检查 Flutter、工程文件及构建产物是否完整")
    except ValueError as exc:
        parser.error(str(exc))
    print(args.target, "云同步版" if config else "仅本地版", "已构建并核对，未安装或发布")


if __name__ == "__main__":
    main()
