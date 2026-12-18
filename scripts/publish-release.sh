#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# SubTrack 一键确定性构建 (.dmg) + Ed25519 内嵌签名 + SHA256 清单 + 三平台发布脚本
# ==============================================================================
# 公开发行仓 (Public): a1meon/subtrack-releases (CNB P1 -> Gitee P2 -> GitHub P3；Gitee 为 a1meon_admin/subtrack-releases)
# 私有源码仓 (Private): a1meon/subtrack (Gitee 为 a1meon_admin/subtrack；经由 scripts/sync-source.sh 同步)
# 签名实现与客户端 lib/reader/rule_verifier.dart / tool/sign_rules.dart 100% 对齐。
# 严禁打印任何 Token / 私钥明文，严禁硬编码本机用户绝对路径。

readonly NAMESPACE="a1meon"
readonly RELEASE_REPO="${NAMESPACE}/subtrack-releases"
# Gitee 命名空间与 CNB / GitHub 不同
readonly GITEE_RELEASE_REPO="a1meon_admin/subtrack-releases"
readonly KEYCHAIN_ACCOUNT="${KEYCHAIN_ACCOUNT:-a1meon}"
readonly KEYCHAIN_ED25519_SERVICE="${KEYCHAIN_ED25519_SERVICE:-subtrack-release-ed25519}"
readonly KEYCHAIN_GITEE_SERVICE="${KEYCHAIN_GITEE_SERVICE:-subtrack-gitee-token}"
readonly MIN_FREE_KIB=$((5 * 1024 * 1024)) # 5 GiB
readonly GITEE_KEEP_RELEASES="${GITEE_KEEP_RELEASES:-8}"
readonly RETRY_DELAYS=(2 5 10)

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

resolve_bin() {
  local override="$1"
  local name="$2"
  shift 2
  if [[ -n "$override" ]]; then
    printf '%s\n' "$override"
    return 0
  fi
  if command -v "$name" >/dev/null 2>&1; then
    command -v "$name"
    return 0
  fi
  local candidate
  for candidate in "$@"; do
    if [[ -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  printf '%s\n' "$name"
}

readonly CNB_BIN="$(resolve_bin "${CNB_BIN:-}" cnb "${HOME}/.local/bin/cnb")"
readonly GH_BIN="$(resolve_bin "${GH_BIN:-}" gh "${HOME}/.local/bin/gh")"
readonly DART_BIN="$(resolve_bin "${DART_BIN:-}" dart "${HOME}/development/flutter/bin/dart" "${HOME}/.local/bin/dart")"
readonly FLUTTER_BIN="$(resolve_bin "${FLUTTER_BIN:-}" flutter "${HOME}/development/flutter/bin/flutter" "${HOME}/.local/bin/flutter")"

REPO_ROOT=""
VERSION=""
BUILD_NUMBER=""
MIN_SUPPORTED_VERSION="0.1.0"
RULES_FILE=""
RULES_DIR=""
CATALOG_FILE=""
RULES_VERSION=""
NOTES_FILE=""
IOS_VERSION=""
IOS_BUILD=""
IOS_TESTFLIGHT_URL=""
EXPECTED_PUBKEY_B64="${APP_UPDATE_PUBLIC_KEY:-}"
SKIP_BUILD=0
STAGE_ONLY=0

SECURE_TMP_DIR=""
SEED_KEY_FILE=""
DERIVED_PUBKEY_B64=""
GITEE_CURL_CFG=""
EFFECTIVE_DART_DEFINES_FILE=""
FLUTTER_BUILD_ARGS=()

usage() {
  cat <<'EOF'
用法:
  scripts/publish-release.sh --version <X.Y.Z> [选项]

说明:
  完成 SubTrack 确定性 macOS arm64 构建（主产物 .dmg）、可选规则整包组装（schema: 2）、
  latest.json 清单生成、通过仓库纯 Dart 工具 tool/sign_rules.dart 嵌入顶层 Ed25519
  "signature" 字段并调用同一工具完成本地公钥自验签断言、最后基于已签名定稿文件生成
  SHA256SUMS.txt；随后同步私有源码仓（a1meon/subtrack）并发布到 CNB (P1) / Gitee (P2) /
  GitHub (P3) 公开发行仓（a1meon/subtrack-releases，Gitee 为 a1meon_admin/subtrack-releases），完成无 Token 匿名回环核验后
  自动清理 dist/ 与 build/。

选项:
  --version <X.Y.Z>               目标语义版本号（不含前导 v，例如: 1.0.0）
  --build-number <N>              构建号整数（默认从 pubspec.yaml 的 version:+N 读取）
  --min-supported-version <X.Y.Z> 最低兼容版本（默认: 0.1.0）
  --rules-file <path>             可选：整包规则 JSON 或单平台规则 JSON 路径
  --rules-dir <dir>               可选：平台规则目录（例如 rules/，自动组装 schema: 2 整包）
  --catalog-file <path>           可选：平台目录 JSON（默认: assets/platforms.json）
  --rules-version <N>             可选：规则整包单调递增 catalogVersion 整数（默认同 --build-number）
  --notes-file <path>             可选：Release 说明 Markdown 文件路径（省略则自动生成）
  --ios-version <X.Y.Z>           可选：latest.json 中 ios.latestVersion（默认同 --version）
  --ios-build <N>                 可选：latest.json 中 ios.latestBuild（默认同 --build-number）
  --ios-testflight-url <url>      可选：latest.json 中 ios.testflightUrl（仅允许 testflight.apple.com / apps.apple.com）
  --pubkey <base64>               可选：32 字节原始 Ed25519 公钥 Base64，用于交叉断言私钥匹配
  --skip-build                    跳过 flutter build macos，复用 dist/v<X.Y.Z>/*.dmg 或已有 build/ 产物
  --stage-only                    仅在 dist/v<X.Y.Z>/ 本地打包、签名、验签并生成 SHA256SUMS.txt，不打 Tag/不推送/不上传
  -h, --help                      显示本帮助与 Keychain 密钥初始化命令

可选环境变量:
  DART_DEFINES_FILE               构建时透传给 flutter build macos --dart-define-from-file=<path>（自动注入并锁定 APP_VERSION / APP_BUILD_NUMBER / APP_UPDATE_PUBLIC_KEY / RULE_PUBLIC_KEY）
  APP_UPDATE_PUBLIC_KEY           可选：预期 32 字节原始 Ed25519 公钥 Base64（同 --pubkey）
  CNB_BIN / GH_BIN                覆盖 cnb / gh 可执行路径（默认优先 PATH，回退 ${HOME}/.local/bin/）
  DART_BIN / FLUTTER_BIN          覆盖 dart / flutter 路径（默认优先 PATH，回退 ${HOME}/development/flutter/bin/）
  GITEE_KEEP_RELEASES             Gitee 保留大体积安装包附件的最近版本数（默认: 8）
  SKIP_CLEANUP                    设为 1 时保留 dist/ 与 build/ 便于排错（默认: 0）

================================================================================
macOS Keychain 密钥初始化命令（与 lib/reader/rule_verifier.dart 100% 对齐）
================================================================================

1) 使用仓库内置纯 Dart 工具生成 32 字节 Ed25519 私钥种子并写入 macOS Keychain（私钥绝不入库）:
   umask 077
   tmpseed="$(mktemp)"
   dart run tool/sign_rules.dart keygen --out "$tmpseed"
   # 上述命令会打印 RULE_PUBLIC_KEY=<32字节原始公钥Base64>，可同时配置为 APP_UPDATE_PUBLIC_KEY / RULE_PUBLIC_KEY
   security add-generic-password -U -a a1meon -s subtrack-release-ed25519 \
     -w "$(tr -d '\r\n' < "$tmpseed")"
   dd if=/dev/zero of="$tmpseed" bs=1 count="$(wc -c < "$tmpseed" | tr -d ' ')" conv=notrunc 2>/dev/null || true
   rm -f "$tmpseed"

2) 将 Gitee Personal Access Token（需具备 projects / releases 权限）写入 macOS Keychain:
   read -r -s -p "Gitee Token: " GITEE_TOKEN && echo
   security add-generic-password -U -a a1meon -s subtrack-gitee-token -w "$GITEE_TOKEN"
   unset GITEE_TOKEN

3) 登录 CNB 与 GitHub CLI:
   cnb login
   gh auth login
EOF
}

log_info() {
  printf '[publish-release] %s\n' "$*"
}

log_warn() {
  printf '[publish-release][WARN] %s\n' "$*" >&2
}

log_err() {
  printf '[publish-release][ERROR] %s\n' "$*" >&2
}

secure_wipe_file() {
  local f="$1"
  if [[ -n "$f" && -f "$f" ]]; then
    local sz
    sz="$(wc -c < "$f" | tr -d ' ')"
    if [[ "$sz" -gt 0 ]]; then
      dd if=/dev/zero of="$f" bs=1 count="$sz" conv=notrunc >/dev/null 2>&1 || true
    fi
    rm -f "$f"
  fi
}

cleanup() {
  if [[ -n "$SEED_KEY_FILE" ]]; then
    secure_wipe_file "$SEED_KEY_FILE"
    SEED_KEY_FILE=""
  fi
  if [[ -n "$GITEE_CURL_CFG" ]]; then
    secure_wipe_file "$GITEE_CURL_CFG"
    GITEE_CURL_CFG=""
  fi
  if [[ -n "$EFFECTIVE_DART_DEFINES_FILE" ]]; then
    secure_wipe_file "$EFFECTIVE_DART_DEFINES_FILE"
    EFFECTIVE_DART_DEFINES_FILE=""
  fi
  if [[ -n "$SECURE_TMP_DIR" && -d "$SECURE_TMP_DIR" ]]; then
    local f
    while IFS= read -r -d '' f; do
      secure_wipe_file "$f"
    done < <(find "$SECURE_TMP_DIR" -type f -print0 2>/dev/null || true)
    rm -rf "$SECURE_TMP_DIR"
    SECURE_TMP_DIR=""
  fi
}
trap cleanup EXIT INT TERM

require_cmd() {
  local cmd="$1"
  if [[ "$cmd" == /* ]]; then
    [[ -x "$cmd" ]] || { log_err "缺少可执行程序: $cmd"; exit 1; }
  else
    command -v "$cmd" >/dev/null 2>&1 || { log_err "缺少依赖命令: $cmd"; exit 1; }
  fi
}

sha256_of() {
  shasum -a 256 "$1" | awk '{print $1}'
}

file_size_of() {
  stat -f '%z' "$1"
}

run_with_retry() {
  local desc="$1"
  shift
  local max_retries="${#RETRY_DELAYS[@]}"
  local attempt=0
  local rc=0

  while true; do
    attempt=$((attempt + 1))
    set +e
    "$@"
    rc=$?
    set -e
    if [[ "$rc" -eq 0 ]]; then
      return 0
    fi
    if [[ "$attempt" -le "$max_retries" ]]; then
      local delay="${RETRY_DELAYS[$((attempt - 1))]}"
      log_warn "${desc} 失败 (exit=${rc})，${delay}s 后进行第 ${attempt}/${max_retries} 次重试..."
      sleep "$delay"
    else
      log_err "${desc} 在重试 ${max_retries} 次后仍失败 (exit=${rc})。"
      return "$rc"
    fi
  done
}

read_keychain_secret_to_file() {
  local service="$1"
  local dest_file="$2"
  : > "$dest_file"
  chmod 600 "$dest_file"

  if security find-generic-password -a "$KEYCHAIN_ACCOUNT" -s "$service" -w > "$dest_file" 2>/dev/null; then
    return 0
  fi
  if security find-generic-password -s "$service" -w > "$dest_file" 2>/dev/null; then
    return 0
  fi

  secure_wipe_file "$dest_file"
  log_err "无法从 macOS Keychain 读取条目 service='${service}'（account='${KEYCHAIN_ACCOUNT}'）。请运行 --help 查看初始化命令。"
  exit 1
}

# Load 32-byte raw Ed25519 seed (Base64) from macOS Keychain into a 0600 temp file
# and derive the matching 32-byte raw public key (Base64, RFC 8032 §5.1.5) for
# immediate verification via `dart run tool/sign_rules.dart verify`.
load_ed25519_seed_and_pubkey() {
  local raw_seed_file="${SECURE_TMP_DIR}/ed25519.seed.raw"
  SEED_KEY_FILE="${SECURE_TMP_DIR}/ed25519.seed.b64"
  : > "$SEED_KEY_FILE"
  chmod 600 "$SEED_KEY_FILE"

  if [[ -n "${SUBTRACK_SIGNING_KEY_FILE:-}" ]]; then
    [[ -f "${SUBTRACK_SIGNING_KEY_FILE}" ]] || { log_err "SUBTRACK_SIGNING_KEY_FILE 不存在"; exit 1; }
    cp "${SUBTRACK_SIGNING_KEY_FILE}" "$raw_seed_file"
    chmod 600 "$raw_seed_file"
  else
    log_info "从 macOS Keychain 加载 Ed25519 32 字节私钥种子（绝不回显明文）..."
    read_keychain_secret_to_file "$KEYCHAIN_ED25519_SERVICE" "$raw_seed_file"
  fi

  DERIVED_PUBKEY_B64="$(python3 - "$raw_seed_file" "$SEED_KEY_FILE" <<'PYEOF'
import base64
import hashlib
import pathlib
import sys

raw_path = pathlib.Path(sys.argv[1])
out_path = pathlib.Path(sys.argv[2])

text = "".join(raw_path.read_text(encoding="utf-8", errors="strict").split())
if not text:
    sys.stderr.write("[publish-release][ERROR] Ed25519 私钥种子为空。\n")
    sys.exit(1)

try:
    seed = base64.b64decode(text, validate=True)
except Exception:
    sys.stderr.write("[publish-release][ERROR] Ed25519 私钥种子不是合法 Base64（需使用 tool/sign_rules.dart keygen 生成的 32 字节原始种子 Base64）。\n")
    sys.exit(1)

if len(seed) != 32:
    sys.stderr.write(f"[publish-release][ERROR] Ed25519 私钥种子长度必须为 32 字节（当前 {len(seed)} 字节）。请使用 dart run tool/sign_rules.dart keygen 生成。\n")
    sys.exit(1)

out_path.write_text(base64.b64encode(seed).decode("ascii") + "\n", encoding="utf-8")

# RFC 8032 §5.1.5 pure-stdlib Ed25519 public key derivation (matches tool/ed25519_signer.dart)
P = (1 << 255) - 19
D = (-121665 * pow(121666, P - 2, P)) % P
SQRT_M1 = pow(2, (P - 1) // 4, P)

def recover_x(y: int, sign: int) -> int:
    y2 = (y * y) % P
    u = (y2 - 1) % P
    v = (D * y2 + 1) % P
    x = (u * pow(v, 3, P) * pow((u * pow(v, 7, P)) % P, (P - 5) // 8, P)) % P
    if (v * x * x) % P != u:
        x = (x * SQRT_M1) % P
    if (x & 1) != sign:
        x = (-x) % P
    return x

def pt_add(p1, p2):
    x1, y1, z1, t1 = p1
    x2, y2, z2, t2 = p2
    a = ((y1 - x1) * (y2 - x2)) % P
    b = ((y1 + x1) * (y2 + x2)) % P
    c = (2 * D * t1 * t2) % P
    d = (2 * z1 * z2) % P
    e = (b - a) % P
    f = (d - c) % P
    g = (d + c) % P
    h = (b + a) % P
    return ((e * f) % P, (g * h) % P, (f * g) % P, (e * h) % P)

def pt_mul(pt, scalar: int):
    res = (0, 1, 1, 0)
    addend = pt
    k = scalar
    while k > 0:
        if k & 1:
            res = pt_add(res, addend)
        addend = pt_add(addend, addend)
        k >>= 1
    return res

def pt_encode(pt) -> bytes:
    x, y, z, _ = pt
    inv_z = pow(z, P - 2, P)
    px = (x * inv_z) % P
    py = (y * inv_z) % P
    b = bytearray(py.to_bytes(32, "little"))
    if px & 1:
        b[31] |= 0x80
    return bytes(b)

by = (4 * pow(5, P - 2, P)) % P
bx = recover_x(by, 0)
base_pt = (bx, by, 1, (bx * by) % P)

digest = bytearray(hashlib.sha512(seed).digest()[:32])
digest[0] &= 248
digest[31] &= 127
digest[31] |= 64
scalar = int.from_bytes(digest, "little")
pub = pt_encode(pt_mul(base_pt, scalar))
print(base64.b64encode(pub).decode("ascii"))
PYEOF
  )"
  chmod 600 "$SEED_KEY_FILE"
  secure_wipe_file "$raw_seed_file"

  if [[ -n "$EXPECTED_PUBKEY_B64" && "$DERIVED_PUBKEY_B64" != "$EXPECTED_PUBKEY_B64" ]]; then
    secure_wipe_file "$SEED_KEY_FILE"
    SEED_KEY_FILE=""
    log_err "Keychain 私钥推导出的公钥与指定 --pubkey / APP_UPDATE_PUBLIC_KEY 不匹配！"
    exit 1
  fi
}

dart_sign_json_inplace() {
  local target_file="$1"
  (
    cd "$REPO_ROOT"
    "$DART_BIN" run tool/sign_rules.dart sign "$target_file" --key "$SEED_KEY_FILE" >/dev/null
  )
}

dart_verify_json_file() {
  local target_file="$1"
  (
    cd "$REPO_ROOT"
    if ! "$DART_BIN" run tool/sign_rules.dart verify "$target_file" --pubkey "$DERIVED_PUBKEY_B64" >/dev/null; then
      log_err "tool/sign_rules.dart (RuleVerifier) 本地自验签失败: ${target_file}"
      exit 1
    fi
  )
}

# Build & double-sign a schema:2 rules bundle (each inner platform rule signed + outer bundle signed)
assemble_and_sign_rules_bundle() {
  local out_latest="$1"
  local out_versioned="$2"
  local catalog_ver="$3"
  local published_at="$4"
  local inner_dir="${SECURE_TMP_DIR}/rules_inner"
  mkdir -p "$inner_dir"

  # 1. Extract / normalize inner platform rules into individual JSON files in $inner_dir
  local catalog_meta="${SECURE_TMP_DIR}/rules_catalog_meta.json"
  python3 - "$RULES_FILE" "$RULES_DIR" "$CATALOG_FILE" "$catalog_ver" "$published_at" "$inner_dir" "$catalog_meta" <<'PYEOF'
import json
import pathlib
import sys

rules_file, rules_dir, catalog_file, catalog_ver_s, published_at, inner_dir_s, meta_out_s = sys.argv[1:8]
inner_dir = pathlib.Path(inner_dir_s)
catalog_ver = int(catalog_ver_s)

CATEGORY_MAP = {
    "ai": "ai_tools",
    "storage": "other",
}

def normalize_platform_entry(entry: dict) -> dict:
    item = dict(entry)
    cat = item.get("category", "other")
    item["category"] = CATEGORY_MAP.get(cat, cat)
    item.setdefault("readChannel", None)
    if "planPresets" not in item or item["planPresets"] is None:
        item["planPresets"] = []
    return item

base_platforms = []
if catalog_file and pathlib.Path(catalog_file).is_file():
    cat_doc = json.loads(pathlib.Path(catalog_file).read_text(encoding="utf-8"))
    if isinstance(cat_doc, dict) and isinstance(cat_doc.get("platforms"), list):
        base_platforms = [normalize_platform_entry(p) for p in cat_doc["platforms"] if isinstance(p, dict)]

platforms_list = []
rules_map = {}

if rules_file:
    src_doc = json.loads(pathlib.Path(rules_file).read_text(encoding="utf-8"))
    if not isinstance(src_doc, dict):
        sys.stderr.write("[publish-release][ERROR] --rules-file 必须是 JSON 对象\n")
        sys.exit(1)
    if "rules" in src_doc and isinstance(src_doc["rules"], dict):
        # Pre-assembled bundle JSON
        if isinstance(src_doc.get("platforms"), list):
            platforms_list = [normalize_platform_entry(p) for p in src_doc["platforms"] if isinstance(p, dict)]
        else:
            platforms_list = base_platforms
        for pid, r_obj in sorted(src_doc["rules"].items()):
            if not isinstance(r_obj, dict):
                sys.stderr.write(f"[publish-release][ERROR] rules.{pid} 必须是 JSON 对象\n")
                sys.exit(1)
            rules_map[str(pid)] = r_obj
    elif "platformId" in src_doc:
        # Single-platform rule JSON wrapped into schema:2 bundle
        pid = str(src_doc["platformId"])
        rules_map[pid] = src_doc
        platforms_list = base_platforms
    else:
        sys.stderr.write("[publish-release][ERROR] 无法识别 --rules-file 结构（需为含 rules 字典的整包或含 platformId 的单平台规则）\n")
        sys.exit(1)
elif rules_dir:
    rdir = pathlib.Path(rules_dir)
    platforms_list = base_platforms
    for jf in sorted(rdir.glob("*.json")):
        if jf.name == "index.json" or jf.name.startswith("rules-"):
            continue
        doc = json.loads(jf.read_text(encoding="utf-8"))
        if isinstance(doc, dict) and isinstance(doc.get("platformId"), str) and doc["platformId"].strip():
            rules_map[doc["platformId"].strip()] = doc

# Sync ruleVersion on matching platform catalog entries
by_pid = {p.get("platformId"): p for p in platforms_list if isinstance(p.get("platformId"), str)}
for pid, r_obj in sorted(rules_map.items()):
    if pid in by_pid and isinstance(r_obj.get("version"), int):
        by_pid[pid]["ruleVersion"] = r_obj["version"]
    out_f = inner_dir / f"{pid}.json"
    out_f.write_text(json.dumps(r_obj, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

meta = {
    "schema": 2,
    "catalogVersion": catalog_ver,
    "publishedAt": published_at,
    "platforms": platforms_list,
    "ruleIds": sorted(rules_map.keys()),
}
pathlib.Path(meta_out_s).write_text(json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
PYEOF

  # 2. Sign and immediately verify EVERY inner platform rule via tool/sign_rules.dart
  local rf
  while IFS= read -r rf; do
    [[ -f "$rf" ]] || continue
    dart_sign_json_inplace "$rf"
    dart_verify_json_file "$rf"
  done < <(LC_ALL=C find "$inner_dir" -maxdepth 1 -name '*.json' -type f | LC_ALL=C sort)

  # 3. Assemble outer schema:2 bundle containing signed inner platform rules
  python3 - "$catalog_meta" "$inner_dir" "$out_latest" <<'PYEOF'
import json
import pathlib
import sys

meta = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
inner_dir = pathlib.Path(sys.argv[2])
out_latest = pathlib.Path(sys.argv[3])

signed_rules = {}
for pid in meta["ruleIds"]:
    signed_rules[pid] = json.loads((inner_dir / f"{pid}.json").read_text(encoding="utf-8"))

bundle = {
    "schema": meta["schema"],
    "catalogVersion": meta["catalogVersion"],
    "publishedAt": meta["publishedAt"],
    "platforms": meta["platforms"],
    "rules": signed_rules,
}
out_latest.write_text(json.dumps(bundle, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
PYEOF

  # 4. Sign outer bundle & verify both outer bundle and every embedded inner rule
  dart_sign_json_inplace "$out_latest"
  dart_verify_json_file "$out_latest"
  verify_rules_bundle_double_layer "$out_latest"

  cp "$out_latest" "$out_versioned"
  dart_verify_json_file "$out_versioned"
  log_info "规则整包双层 Ed25519 签名与自验签通过: $(basename "$out_latest"), $(basename "$out_versioned")"
}

verify_rules_bundle_double_layer() {
  local bundle_path="$1"
  dart_verify_json_file "$bundle_path"

  local verify_dir="${SECURE_TMP_DIR}/verify_inner_rules"
  rm -rf "$verify_dir"
  mkdir -p "$verify_dir"

  python3 - "$bundle_path" "$verify_dir" <<'PYEOF'
import json
import pathlib
import sys

doc = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
out_dir = pathlib.Path(sys.argv[2])
rules = doc.get("rules", {})
if not isinstance(rules, dict):
    sys.stderr.write("[publish-release][ERROR] 规则整包缺少有效的 rules 字典\n")
    sys.exit(1)
for pid, robj in sorted(rules.items()):
    (out_dir / f"{pid}.json").write_text(json.dumps(robj, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
PYEOF

  local f
  while IFS= read -r f; do
    [[ -f "$f" ]] || continue
    dart_verify_json_file "$f"
  done < <(LC_ALL=C find "$verify_dir" -maxdepth 1 -name '*.json' -type f | LC_ALL=C sort)
  rm -rf "$verify_dir"
}

validate_ios_url() {
  local url="$1"
  [[ -z "$url" ]] && return 0
  python3 - "$url" <<'PYEOF'
import sys
from urllib.parse import urlsplit

u = urlsplit(sys.argv[1])
if u.scheme != "https" or u.hostname not in ("testflight.apple.com", "apps.apple.com"):
    sys.stderr.write(
        "[publish-release][ERROR] --ios-testflight-url 仅允许 https://testflight.apple.com 或 https://apps.apple.com 白名单主机（docs/architecture.md §11.2）。\n"
    )
    sys.exit(1)
PYEOF
}

default_build_number_from_pubspec() {
  python3 - "${REPO_ROOT}/pubspec.yaml" <<'PYEOF'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
if p.is_file():
    for line in p.read_text(encoding="utf-8").splitlines():
        m = re.match(r"^\s*version:\s*[^+\s]+\+(\d+)\s*$", line)
        if m:
            print(m.group(1))
            sys.exit(0)
print("1")
PYEOF
}

preflight_checks() {
  log_info "执行发布前置检查..."

  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    log_err "当前目录不是 Git 仓库"
    exit 1
  fi

  REPO_ROOT="$(git rev-parse --show-toplevel)"
  cd "$REPO_ROOT"

  if [[ -z "$CATALOG_FILE" && -f "${REPO_ROOT}/assets/platforms.json" ]]; then
    CATALOG_FILE="${REPO_ROOT}/assets/platforms.json"
  fi
  if [[ -z "$BUILD_NUMBER" ]]; then
    BUILD_NUMBER="$(default_build_number_from_pubspec)"
  fi
  if [[ -z "$RULES_VERSION" ]]; then
    RULES_VERSION="$BUILD_NUMBER"
  fi
  if [[ -z "$IOS_VERSION" ]]; then
    IOS_VERSION="$VERSION"
  fi
  if [[ -z "$IOS_BUILD" ]]; then
    IOS_BUILD="$BUILD_NUMBER"
  fi

  validate_ios_url "$IOS_TESTFLIGHT_URL"

  # 1. Native arm64 environment check
  local arch_name translated
  arch_name="$(uname -m)"
  translated="$(sysctl -n sysctl.proc_translated 2>/dev/null || echo 0)"
  if [[ "$arch_name" != "arm64" || "$translated" != "0" ]]; then
    log_err "必须在原生 Apple Silicon (arch -arm64) 环境下发布，当前 uname -m=${arch_name}, proc_translated=${translated}（请通过 arch -arm64 scripts/publish-release.sh ... 执行）"
    exit 1
  fi

  # 2. Clean working tree & main branch (enforced for real releases; relaxed only in --stage-only)
  if [[ "$STAGE_ONLY" -eq 0 ]]; then
    if [[ -n "$(git status --porcelain)" ]]; then
      log_err "工作区不干净，请先提交或清理未提交更改后再发布。"
      git status --short >&2
      exit 1
    fi

    local cur_branch
    cur_branch="$(git rev-parse --abbrev-ref HEAD)"
    if [[ "$cur_branch" != "main" ]]; then
      log_err "必须在 main 分支执行发布，当前分支: ${cur_branch}"
      exit 1
    fi
  else
    log_warn "--stage-only 模式：跳过 clean-tree / main 分支与远端上传检查，仅本地打包、签名与验签。"
  fi

  # 3. Free disk space >= 5 GiB
  local avail_kib
  avail_kib="$(df -k "$REPO_ROOT" | awk 'NR==2 {print $4}')"
  if [[ -z "$avail_kib" || "$avail_kib" -lt "$MIN_FREE_KIB" ]]; then
    log_err "本机可用磁盘空间不足 5 GiB（当前约 $(( ${avail_kib:-0} / 1024 / 1024 )) GiB），已中止发布。"
    exit 1
  fi

  # 4. Required tools
  require_cmd git
  require_cmd curl
  require_cmd jq
  require_cmd shasum
  require_cmd ditto
  require_cmd hdiutil
  require_cmd security
  require_cmd python3
  require_cmd "$DART_BIN"
  if [[ "$SKIP_BUILD" -eq 0 ]]; then
    require_cmd "$FLUTTER_BIN"
  fi
  if [[ "$STAGE_ONLY" -eq 0 ]]; then
    require_cmd "$CNB_BIN"
    require_cmd "$GH_BIN"
    [[ -x "${SCRIPT_DIR}/sync-source.sh" ]] || { log_err "缺少可执行脚本: ${SCRIPT_DIR}/sync-source.sh"; exit 1; }
  fi
  [[ -f "${REPO_ROOT}/tool/sign_rules.dart" ]] || { log_err "缺少仓库签名工具: ${REPO_ROOT}/tool/sign_rules.dart"; exit 1; }

  # 5. Verify Keychain items exist before building (silent, never printed)
  if [[ -z "${SUBTRACK_SIGNING_KEY_FILE:-}" ]]; then
    if ! security find-generic-password -a "$KEYCHAIN_ACCOUNT" -s "$KEYCHAIN_ED25519_SERVICE" >/dev/null 2>&1 \
       && ! security find-generic-password -s "$KEYCHAIN_ED25519_SERVICE" >/dev/null 2>&1; then
      log_err "Keychain 中未找到 Ed25519 私钥种子条目 '${KEYCHAIN_ED25519_SERVICE}'。请运行 --help 查看初始化命令。"
      exit 1
    fi
  fi
  if [[ "$STAGE_ONLY" -eq 0 ]]; then
    if ! security find-generic-password -a "$KEYCHAIN_ACCOUNT" -s "$KEYCHAIN_GITEE_SERVICE" >/dev/null 2>&1 \
       && ! security find-generic-password -s "$KEYCHAIN_GITEE_SERVICE" >/dev/null 2>&1; then
      log_err "Keychain 中未找到 Gitee Token 条目 '${KEYCHAIN_GITEE_SERVICE}'。请运行 --help 查看初始化命令。"
      exit 1
    fi
  fi

  # 6. Validate optional input files
  if [[ -n "$RULES_FILE" && -n "$RULES_DIR" ]]; then
    log_err "--rules-file 与 --rules-dir 不可同时指定"
    exit 2
  fi
  if [[ -n "$RULES_FILE" ]]; then
    [[ -f "$RULES_FILE" ]] || { log_err "指定的规则文件不存在: ${RULES_FILE}"; exit 1; }
    jq empty "$RULES_FILE" >/dev/null 2>&1 || { log_err "指定的规则文件不是合法 JSON: ${RULES_FILE}"; exit 1; }
  fi
  if [[ -n "$RULES_DIR" ]]; then
    [[ -d "$RULES_DIR" ]] || { log_err "指定的规则目录不存在: ${RULES_DIR}"; exit 1; }
  fi
  if [[ -n "$NOTES_FILE" ]]; then
    [[ -f "$NOTES_FILE" ]] || { log_err "指定的 Release Notes 文件不存在: ${NOTES_FILE}"; exit 1; }
  fi

  # 7. Verify target tag consistency if it already exists locally
  if [[ "$STAGE_ONLY" -eq 0 ]]; then
    local tag="v${VERSION}"
    if git show-ref --verify --quiet "refs/tags/${tag}"; then
      local tag_commit head_commit
      tag_commit="$(git rev-list -n 1 "refs/tags/${tag}")"
      head_commit="$(git rev-parse HEAD)"
      if [[ "$tag_commit" != "$head_commit" ]]; then
        log_err "本地 Tag ${tag} 已存在且指向不同提交 (${tag_commit:0:10} != HEAD ${head_commit:0:10})，已中止。"
        exit 1
      fi
      log_info "本地 Tag ${tag} 已存在且指向当前 HEAD (${head_commit:0:10})，将以幂等模式继续。"
    fi
  fi

  log_info "前置检查全部通过（arch=arm64, build=${BUILD_NUMBER}, avail=$((avail_kib / 1024 / 1024))GiB）。"
}

package_app_to_dmg() {
  local app_bundle="$1"
  local out_dmg="$2"
  local dmg_stage="${SECURE_TMP_DIR}/dmg_stage"
  rm -rf "$dmg_stage"
  mkdir -p "$dmg_stage"

  ditto "$app_bundle" "${dmg_stage}/SubTrack.app"
  ln -s /Applications "${dmg_stage}/Applications"

  log_info "使用 hdiutil 生成压缩 macOS .dmg: ${out_dmg}"
  hdiutil create \
    -volname "SubTrack" \
    -srcfolder "$dmg_stage" \
    -ov \
    -format UDZO \
    "$out_dmg" >/dev/null

  rm -rf "$dmg_stage"
}

prepare_release_notes() {
  local tag="v${VERSION}"
  local out_notes="${SECURE_TMP_DIR}/release-notes.md"
  if [[ -n "$NOTES_FILE" ]]; then
    cp "$NOTES_FILE" "$out_notes"
  else
    cat > "$out_notes" <<EOF
## SubTrack ${tag}

- macOS Apple Silicon 主安装包：\`SubTrack-${VERSION}-macos-arm64.dmg\`
- 更新清单：\`latest.json\`（内嵌 Ed25519 顶层 \`signature\` 字段，与客户端 \`RuleVerifier\` 一致）
- 校验清单：\`SHA256SUMS.txt\`（基于全部已签名定稿产物生成）
- 发行日期：$(date -u '+%Y-%m-%dT%H:%M:%SZ')
EOF
  fi
  printf '%s\n' "$out_notes"
}

# Assemble deterministic `flutter build macos --release` arguments.
#
# Flutter's `extractDartDefines` loads `--dart-define-from-file` first and appends
# `--dart-define` afterwards (last `-D` wins). To guarantee CLI `--version` /
# `--build-number` and the derived Ed25519 public key can never be shadowed by
# stale or empty entries in `DART_DEFINES_FILE`, we also validate any non-empty
# public keys in `DART_DEFINES_FILE` against `DERIVED_PUBKEY_B64` and strip the
# four release-managed keys into a 0600 temp JSON file when present.
assemble_flutter_build_args() {
  if [[ -z "$DERIVED_PUBKEY_B64" ]]; then
    log_err "尚未加载 Ed25519 密钥并派生公钥，无法组装 Flutter 构建参数。"
    exit 1
  fi

  FLUTTER_BUILD_ARGS=(
    build macos --release
    "--build-name=${VERSION}"
    "--build-number=${BUILD_NUMBER}"
  )
  EFFECTIVE_DART_DEFINES_FILE=""

  if [[ -n "${DART_DEFINES_FILE:-}" ]]; then
    [[ -f "${DART_DEFINES_FILE}" ]] || { log_err "DART_DEFINES_FILE 不存在: ${DART_DEFINES_FILE}"; exit 1; }

    local sanitized_file="${SECURE_TMP_DIR}/dart_defines.effective.json"
    local mode
    if ! mode="$(python3 - "${DART_DEFINES_FILE}" "$sanitized_file" "$VERSION" "$BUILD_NUMBER" "$DERIVED_PUBKEY_B64" <<'PYEOF'
import json
import pathlib
import sys

src_path = pathlib.Path(sys.argv[1])
out_path = pathlib.Path(sys.argv[2])
version = sys.argv[3]
build_number = sys.argv[4]
derived_pubkey = sys.argv[5]

raw = src_path.read_text(encoding="utf-8")
stripped = raw.lstrip("\ufeff").strip()

if stripped.startswith("{"):
    try:
        data = json.loads(stripped)
    except Exception as exc:
        sys.stderr.write(f"[publish-release][ERROR] DART_DEFINES_FILE 不是合法 JSON: {exc}\n")
        sys.exit(1)
    if not isinstance(data, dict):
        sys.stderr.write("[publish-release][ERROR] DART_DEFINES_FILE 顶层必须是 JSON 对象\n")
        sys.exit(1)
else:
    data = {}
    for lineno, line in enumerate(raw.splitlines(), start=1):
        s = line.strip()
        if not s or s.startswith("#"):
            continue
        if "=" not in s:
            sys.stderr.write(f"[publish-release][ERROR] DART_DEFINES_FILE 第 {lineno} 行格式无效（应为 KEY=VALUE）\n")
            sys.exit(1)
        k, v = s.split("=", 1)
        k = k.strip()
        v = v.strip()
        if len(v) >= 2 and ((v[0] == v[-1] == '"') or (v[0] == v[-1] == "'")):
            v = v[1:-1]
        data[k] = v

def norm_str(val) -> str:
    if val is None:
        return ""
    return str(val).strip()

for key_name in ("APP_UPDATE_PUBLIC_KEY", "RULE_PUBLIC_KEY"):
    if key_name in data:
        val = norm_str(data[key_name])
        if val and val != derived_pubkey:
            sys.stderr.write(
                f"[publish-release][ERROR] DART_DEFINES_FILE 中的 {key_name} 与当前签名私钥派生的公钥不一致，已中止构建。\n"
            )
            sys.exit(1)

if "APP_VERSION" in data:
    val = norm_str(data["APP_VERSION"])
    if val and val != version:
        sys.stderr.write(
            f"[publish-release][WARN] DART_DEFINES_FILE 中的 APP_VERSION={val} 将被命令行 --version={version} 覆盖。\n"
        )

if "APP_BUILD_NUMBER" in data:
    val = norm_str(data["APP_BUILD_NUMBER"])
    if val and val != build_number:
        sys.stderr.write(
            f"[publish-release][WARN] DART_DEFINES_FILE 中的 APP_BUILD_NUMBER={val} 将被命令行 --build-number={build_number} 覆盖。\n"
        )

managed_keys = {"APP_VERSION", "APP_BUILD_NUMBER", "APP_UPDATE_PUBLIC_KEY", "RULE_PUBLIC_KEY"}
has_managed = any(k in data for k in managed_keys)
if not has_managed:
    print("DIRECT")
    sys.exit(0)

remaining = {k: v for k, v in data.items() if k not in managed_keys}
if not remaining:
    print("OMIT")
    sys.exit(0)

out_path.write_text(json.dumps(remaining, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print("SANITIZED")
PYEOF
    )"; then
      exit 1
    fi

    case "$mode" in
      DIRECT)
        FLUTTER_BUILD_ARGS+=("--dart-define-from-file=${DART_DEFINES_FILE}")
        ;;
      SANITIZED)
        chmod 600 "$sanitized_file"
        EFFECTIVE_DART_DEFINES_FILE="$sanitized_file"
        FLUTTER_BUILD_ARGS+=("--dart-define-from-file=${EFFECTIVE_DART_DEFINES_FILE}")
        ;;
      OMIT)
        ;;
      *)
        log_err "解析 DART_DEFINES_FILE 时返回未知状态: ${mode}"
        exit 1
        ;;
    esac
  fi

  FLUTTER_BUILD_ARGS+=(
    "--dart-define=APP_VERSION=${VERSION}"
    "--dart-define=APP_BUILD_NUMBER=${BUILD_NUMBER}"
    "--dart-define=APP_UPDATE_PUBLIC_KEY=${DERIVED_PUBKEY_B64}"
    "--dart-define=RULE_PUBLIC_KEY=${DERIVED_PUBKEY_B64}"
  )
}

build_and_stage_artifacts() {
  local notes_path="$1"
  local tag="v${VERSION}"
  local dist_dir="dist/${tag}"
  local macos_dmg="${dist_dir}/SubTrack-${VERSION}-macos-arm64.dmg"

  mkdir -p "$dist_dir"

  # Load Ed25519 32-byte seed and derive/verify public key BEFORE building so
  # `flutter build macos` embeds the exact signing public key alongside version
  # and build number (and `--skip-build` still enforces the same key assertion).
  load_ed25519_seed_and_pubkey

  if [[ "$SKIP_BUILD" -eq 0 ]]; then
    assemble_flutter_build_args

    rm -rf "$dist_dir"
    mkdir -p "$dist_dir"

    log_info "在原生 arm64 环境下执行 Flutter macOS Release 构建（version=${VERSION}, build=${BUILD_NUMBER}）..."
    arch -arm64 "$FLUTTER_BIN" pub get
    arch -arm64 "$FLUTTER_BIN" "${FLUTTER_BUILD_ARGS[@]}"

    if [[ -n "$EFFECTIVE_DART_DEFINES_FILE" ]]; then
      secure_wipe_file "$EFFECTIVE_DART_DEFINES_FILE"
      EFFECTIVE_DART_DEFINES_FILE=""
    fi

    local app_bundle=""
    if [[ -d "build/macos/Build/Products/Release/SubTrack.app" ]]; then
      app_bundle="build/macos/Build/Products/Release/SubTrack.app"
    elif [[ -d "build/macos/Build/Products/Release/subtrack.app" ]]; then
      app_bundle="build/macos/Build/Products/Release/subtrack.app"
    else
      app_bundle="$(find build/macos/Build/Products/Release -maxdepth 1 -name '*.app' -print -quit 2>/dev/null || true)"
    fi

    if [[ -z "$app_bundle" || ! -d "$app_bundle" ]]; then
      log_err "未在 build/macos/Build/Products/Release/ 找到 .app 构建产物"
      exit 1
    fi

    package_app_to_dmg "$app_bundle" "$macos_dmg"
  else
    rm -f "${dist_dir}/latest.json" "${dist_dir}/SHA256SUMS.txt"
    if [[ ! -f "$macos_dmg" ]]; then
      local existing_app=""
      existing_app="$(find build/macos/Build/Products/Release -maxdepth 1 -name '*.app' -print -quit 2>/dev/null || true)"
      if [[ -n "$existing_app" && -d "$existing_app" ]]; then
        log_info "--skip-build: 从已有 ${existing_app} 打包 ${macos_dmg}"
        package_app_to_dmg "$existing_app" "$macos_dmg"
      else
        log_err "--skip-build 模式下未找到 ${macos_dmg} 或已有 .app 产物"
        exit 1
      fi
    else
      log_info "--skip-build: 复用已有安装包 ${macos_dmg}"
    fi
  fi

  local published_at
  published_at="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"

  # Step 1: Assemble & double-sign rules bundle first (if requested), so latest.json hashes the finalized signed rules file
  local rules_latest=""
  local rules_versioned=""
  if [[ -n "$RULES_FILE" || -n "$RULES_DIR" ]]; then
    rules_latest="${dist_dir}/rules-latest.json"
    rules_versioned="${dist_dir}/rules-v${RULES_VERSION}.json"
    assemble_and_sign_rules_bundle "$rules_latest" "$rules_versioned" "$RULES_VERSION" "$published_at"
  fi

  # Step 2: Generate latest.json aligned with docs/architecture.md §11.2
  local latest_json="${dist_dir}/latest.json"
  python3 - \
    "$VERSION" "$BUILD_NUMBER" "$tag" "$published_at" "$MIN_SUPPORTED_VERSION" \
    "$RELEASE_REPO" "$GITEE_RELEASE_REPO" "$notes_path" "$macos_dmg" \
    "$IOS_VERSION" "$IOS_BUILD" "$IOS_TESTFLIGHT_URL" \
    "$rules_latest" "$rules_versioned" "$latest_json" <<'PYEOF'
import hashlib
import json
import pathlib
import sys

(
    version,
    build_number_s,
    tag,
    published_at,
    min_supported,
    release_repo,
    gitee_release_repo,
    notes_path,
    macos_dmg_s,
    ios_version,
    ios_build_s,
    ios_tf_url,
    rules_latest_s,
    rules_versioned_s,
    out_latest_s,
) = sys.argv[1:16]

build_number = int(build_number_s)
ios_build = int(ios_build_s)
release_notes = pathlib.Path(notes_path).read_text(encoding="utf-8").strip()

def mirror_urls(filename: str) -> dict:
    return {
        "cnb": f"https://cnb.cool/{release_repo}/-/releases/download/{tag}/{filename}",
        "gitee": f"https://gitee.com/{gitee_release_repo}/releases/download/{tag}/{filename}",
        "github": f"https://github.com/{release_repo}/releases/download/{tag}/{filename}",
    }

def sha256_file(p: pathlib.Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()

dmg_path = pathlib.Path(macos_dmg_s)
macos_entry = {
    "latestVersion": version,
    "latestBuild": build_number,
    "minSupportedVersion": min_supported,
    "releaseNotes": release_notes,
    "arch": "arm64",
    "format": "dmg",
    "filename": dmg_path.name,
    "size": dmg_path.stat().st_size,
    "sha256": sha256_file(dmg_path),
    "urls": mirror_urls(dmg_path.name),
}

ios_entry = {
    "latestVersion": ios_version,
    "latestBuild": ios_build,
    "minSupportedVersion": min_supported,
    "releaseNotes": release_notes,
    "testflightUrl": ios_tf_url if ios_tf_url else None,
}

manifest = {
    "schema": 1,
    "version": version,
    "buildNumber": build_number,
    "tag": tag,
    "publishedAt": published_at,
    "minSupportedVersion": min_supported,
    "releaseNotes": release_notes,
    "mirrors": {
        "cnb": f"https://cnb.cool/{release_repo}/-/releases/download/{tag}/{{filename}}",
        "gitee": f"https://gitee.com/{gitee_release_repo}/releases/download/{tag}/{{filename}}",
        "github": f"https://github.com/{release_repo}/releases/download/{tag}/{{filename}}",
    },
    "macos": macos_entry,
    "ios": ios_entry,
}

if rules_latest_s:
    rl = pathlib.Path(rules_latest_s)
    rv = pathlib.Path(rules_versioned_s)
    manifest["rules"] = {
        "filename": rl.name,
        "versionedFilename": rv.name,
        "size": rl.stat().st_size,
        "sha256": sha256_file(rl),
        "urls": mirror_urls(rl.name),
    }

pathlib.Path(out_latest_s).write_text(
    json.dumps(manifest, indent=2, ensure_ascii=False) + "\n",
    encoding="utf-8",
)
PYEOF

  # Step 3: Embed top-level Ed25519 "signature" into latest.json via tool/sign_rules.dart & verify
  dart_sign_json_inplace "$latest_json"
  dart_verify_json_file "$latest_json"
  log_info "latest.json 已嵌入顶层 Ed25519 signature 并通过 tool/sign_rules.dart 本地自验签。"

  # Immediately wipe ephemeral private seed right after all signing finishes
  secure_wipe_file "$SEED_KEY_FILE"
  SEED_KEY_FILE=""
  log_info "临时私钥种子文件已即时覆写擦除。"

  # Step 4: Generate deterministic SHA256SUMS.txt AFTER all JSON files have embedded signatures
  local sums_file="${dist_dir}/SHA256SUMS.txt"
  : > "$sums_file"
  (
    cd "$dist_dir"
    local fname
    while IFS= read -r fname; do
      [[ -z "$fname" ]] && continue
      [[ "$fname" == "SHA256SUMS.txt" ]] && continue
      shasum -a 256 "$fname"
    done < <(LC_ALL=C ls -1 | LC_ALL=C sort)
  ) > "$sums_file"

  # Assert SHA256SUMS.txt matches finalized bytes 100%
  (
    cd "$dist_dir"
    shasum -a 256 -c SHA256SUMS.txt >/dev/null
  )
  log_info "SHA256SUMS.txt 已基于全部已签名定稿文件生成并通过本地字节一致性校验。"
}

cnb_upload_asset() {
  local release_id="$1"
  local file_path="$2"
  local asset_name size resp upload_url verify_url upload_token asset_path

  asset_name="$(basename "$file_path")"
  size="$(file_size_of "$file_path")"

  log_info "[CNB] 申请附件上传地址: ${asset_name} (${size} bytes)"
  resp="$("$CNB_BIN" releases post-release-asset-upload-url \
    --repo "$RELEASE_REPO" \
    --release-id "$release_id" \
    --asset-name "$asset_name" \
    --size "$size" \
    --overwrite \
    --ttl 0)"

  upload_url="$(printf '%s' "$resp" | jq -r '.upload_url // empty')"
  verify_url="$(printf '%s' "$resp" | jq -r '.verify_url // empty')"
  if [[ -z "$upload_url" || -z "$verify_url" ]]; then
    log_err "[CNB] post-release-asset-upload-url 返回缺少 upload_url 或 verify_url: ${asset_name}"
    exit 1
  fi

  read -r upload_token asset_path < <(python3 - "$verify_url" <<'PYEOF'
import sys
from urllib.parse import urlsplit

path = urlsplit(sys.argv[1]).path
marker = "/asset-upload-confirmation/"
idx = path.find(marker)
if idx == -1:
    sys.exit(1)
rest = path[idx + len(marker):].lstrip("/")
parts = rest.split("/", 1)
if len(parts) != 2 or not parts[0] or not parts[1]:
    sys.exit(1)
print(parts[0], parts[1])
PYEOF
  )

  run_with_retry "[CNB] 上传附件 ${asset_name}" \
    curl -fsSL -X PUT --upload-file "$file_path" "$upload_url" -o /dev/null

  # Mandatory --ttl 0 for permanent retention
  run_with_retry "[CNB] 确认附件永久保留 ${asset_name}" \
    "$CNB_BIN" releases post-release-asset-upload-confirmation \
      --repo "$RELEASE_REPO" \
      --release-id "$release_id" \
      --upload-token "$upload_token" \
      --asset-path "$asset_path" \
      --ttl 0 >/dev/null

  log_info "[CNB] 附件已上传并永久确认 (--ttl 0): ${asset_name}"
}

publish_to_cnb() {
  local tag="v${VERSION}"
  local notes_path="$1"
  local dist_dir="$2"
  local release_json="" release_id=""

  log_info "=== [P1] 发布至 CNB (${RELEASE_REPO} ${tag}) ==="
  set +e
  release_json="$("$CNB_BIN" releases get-release-by-tag --repo "$RELEASE_REPO" --tag "$tag" 2>/dev/null)"
  local rc=$?
  set -e

  if [[ "$rc" -eq 0 ]]; then
    release_id="$(printf '%s' "$release_json" | jq -r '.id // empty')"
  fi

  if [[ -n "$release_id" ]]; then
    log_info "[CNB] 发现已有 Release (id=${release_id})，更新元信息并设为最新..."
    "$CNB_BIN" releases patch-release \
      --repo "$RELEASE_REPO" \
      --release-id "$release_id" \
      --name "SubTrack ${tag}" \
      --body-file "$notes_path" \
      --make-latest true >/dev/null
  else
    log_info "[CNB] 创建新 Release ${tag} (--make-latest true)..."
    release_json="$("$CNB_BIN" releases post-release \
      --repo "$RELEASE_REPO" \
      --tag-name "$tag" \
      --name "SubTrack ${tag}" \
      --body-file "$notes_path" \
      --make-latest true)"
    release_id="$(printf '%s' "$release_json" | jq -r '.id // empty')"
  fi

  if [[ -z "$release_id" ]]; then
    log_err "[CNB] 无法解析 Release ID"
    exit 1
  fi

  local f
  while IFS= read -r f; do
    [[ -f "$f" ]] || continue
    cnb_upload_asset "$release_id" "$f"
  done < <(LC_ALL=C find "$dist_dir" -maxdepth 1 -type f | LC_ALL=C sort)
}

init_gitee_curl_config() {
  local raw_token_file="${SECURE_TMP_DIR}/gitee.token"
  GITEE_CURL_CFG="${SECURE_TMP_DIR}/gitee.curl.cfg"
  read_keychain_secret_to_file "$KEYCHAIN_GITEE_SERVICE" "$raw_token_file"

  : > "$GITEE_CURL_CFG"
  chmod 600 "$GITEE_CURL_CFG"
  python3 - "$raw_token_file" "$GITEE_CURL_CFG" <<'PYEOF'
import pathlib, sys
tok = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").strip()
if not tok:
    sys.stderr.write("[publish-release][ERROR] Keychain 中的 subtrack-gitee-token 为空。\n")
    sys.exit(1)
safe = tok.replace("\\", "\\\\").replace('"', '\\"')
pathlib.Path(sys.argv[2]).write_text(f'header = "Authorization: token {safe}"\n', encoding="utf-8")
PYEOF
  secure_wipe_file "$raw_token_file"
}

gitee_prune_old_releases() {
  log_info "[Gitee] 检查历史 Release 数量（配额守护：仅保留最近 ${GITEE_KEEP_RELEASES} 个版本的大体积安装包）..."
  local releases_json
  releases_json="$(curl -fsSL -K "$GITEE_CURL_CFG" \
    "https://gitee.com/api/v5/repos/${GITEE_RELEASE_REPO}/releases?per_page=100&direction=desc")"

  local total_count
  total_count="$(printf '%s' "$releases_json" | jq 'length')"
  if [[ "$total_count" -le "$GITEE_KEEP_RELEASES" ]]; then
    log_info "[Gitee] 当前共 ${total_count} 个 Release（<= ${GITEE_KEEP_RELEASES}），无需清理旧版附件。"
    return 0
  fi

  local old_release_id old_tag
  while IFS=$'\t' read -r old_release_id old_tag; do
    [[ -z "$old_release_id" ]] && continue
    local files_json
    files_json="$(curl -fsSL -K "$GITEE_CURL_CFG" \
      "https://gitee.com/api/v5/repos/${GITEE_RELEASE_REPO}/releases/${old_release_id}/attach_files" || echo '[]')"

    local fid fname fsize
    while IFS=$'\t' read -r fid fname fsize; do
      [[ -z "$fid" ]] && continue
      local is_large_pkg=0
      case "$fname" in
        *.dmg|*.zip|*.pkg|*.ipa|*.apk|*.exe|*.msi|*.AppImage|*.tar.gz)
          is_large_pkg=1
          ;;
      esac
      if [[ "$is_large_pkg" -eq 1 || "${fsize:-0}" -ge 1048576 ]]; then
        log_info "[Gitee] 清理历史版本 ${old_tag} 大体积附件: ${fname} (${fsize} bytes)"
        curl -fsSL -K "$GITEE_CURL_CFG" -X DELETE \
          "https://gitee.com/api/v5/repos/${GITEE_RELEASE_REPO}/releases/${old_release_id}/attach_files/${fid}" \
          -o /dev/null || log_warn "[Gitee] 删除旧附件失败: ${old_tag}/${fname}"
      fi
    done < <(printf '%s' "$files_json" | jq -r '.[] | [.id, .name, (.size // 0)] | @tsv')
  done < <(printf '%s' "$releases_json" | jq -r ".[${GITEE_KEEP_RELEASES}:][] | [.id, .tag_name] | @tsv")
}

publish_to_gitee() {
  local tag="v${VERSION}"
  local notes_path="$1"
  local dist_dir="$2"
  local api_base="https://gitee.com/api/v5/repos/${GITEE_RELEASE_REPO}"

  log_info "=== [P2] 发布至 Gitee (${GITEE_RELEASE_REPO} ${tag}) ==="
  init_gitee_curl_config

  local body_json="${SECURE_TMP_DIR}/gitee-release-body.json"
  python3 - "$tag" "SubTrack ${tag}" "$notes_path" "$body_json" <<'PYEOF'
import json, pathlib, sys
tag, name, notes_path, out_path = sys.argv[1:5]
payload = {
    "tag_name": tag,
    "name": name,
    "body": pathlib.Path(notes_path).read_text(encoding="utf-8"),
    "prerelease": False,
    "target_commitish": "main",
}
pathlib.Path(out_path).write_text(json.dumps(payload, ensure_ascii=False), encoding="utf-8")
PYEOF

  local existing_resp="${SECURE_TMP_DIR}/gitee-existing.json"
  local http_code release_id=""
  http_code="$(curl -sSL -K "$GITEE_CURL_CFG" -o "$existing_resp" -w '%{http_code}' \
    "${api_base}/releases/tags/${tag}" || echo "000")"

  if [[ "$http_code" == "200" ]]; then
    release_id="$(jq -r '.id // empty' "$existing_resp")"
    log_info "[Gitee] 发现已有 Release (id=${release_id})，更新 Release 元信息..."
    curl -fsSL -K "$GITEE_CURL_CFG" -X PATCH \
      -H "Content-Type: application/json" \
      --data-binary "@${body_json}" \
      "${api_base}/releases/${release_id}" -o /dev/null
  else
    log_info "[Gitee] 创建新 Release ${tag}..."
    local created_resp
    created_resp="$(curl -fsSL -K "$GITEE_CURL_CFG" -X POST \
      -H "Content-Type: application/json" \
      --data-binary "@${body_json}" \
      "${api_base}/releases")"
    release_id="$(printf '%s' "$created_resp" | jq -r '.id // empty')"
  fi

  if [[ -z "$release_id" ]]; then
    log_err "[Gitee] 无法解析 Release ID"
    exit 1
  fi

  local existing_files_json
  existing_files_json="$(curl -fsSL -K "$GITEE_CURL_CFG" \
    "${api_base}/releases/${release_id}/attach_files" || echo '[]')"

  local f fname old_id
  while IFS= read -r f; do
    [[ -f "$f" ]] || continue
    fname="$(basename "$f")"
    old_id="$(printf '%s' "$existing_files_json" | jq -r --arg name "$fname" '.[] | select(.name == $name) | .id' | head -n 1)"
    if [[ -n "$old_id" ]]; then
      log_info "[Gitee] 删除已有同名附件以实现幂等覆盖: ${fname} (attach_id=${old_id})"
      curl -fsSL -K "$GITEE_CURL_CFG" -X DELETE \
        "${api_base}/releases/${release_id}/attach_files/${old_id}" -o /dev/null
    fi
    log_info "[Gitee] 上传附件: ${fname}"
    run_with_retry "[Gitee] 上传附件 ${fname}" \
      curl -fsSL -K "$GITEE_CURL_CFG" -X POST \
        -F "file=@${f}" \
        "${api_base}/releases/${release_id}/attach_files" -o /dev/null
  done < <(LC_ALL=C find "$dist_dir" -maxdepth 1 -type f | LC_ALL=C sort)

  gitee_prune_old_releases
  secure_wipe_file "$GITEE_CURL_CFG"
  GITEE_CURL_CFG=""
}

publish_to_github() {
  local tag="v${VERSION}"
  local notes_path="$1"
  local dist_dir="$2"
  local files=()
  local f
  while IFS= read -r f; do
    [[ -f "$f" ]] && files+=("$f")
  done < <(LC_ALL=C find "$dist_dir" -maxdepth 1 -type f | LC_ALL=C sort)

  log_info "=== [P3] 发布至 GitHub (${RELEASE_REPO} ${tag}) ==="
  if "$GH_BIN" release view "$tag" --repo "$RELEASE_REPO" >/dev/null 2>&1; then
    log_info "[GitHub] 发现已有 Release ${tag}，更新说明并以 --clobber 幂等上传附件..."
    run_with_retry "[GitHub] 更新 Release ${tag}" \
      "$GH_BIN" release edit "$tag" \
        --repo "$RELEASE_REPO" \
        --title "SubTrack ${tag}" \
        --notes-file "$notes_path" \
        --latest
    run_with_retry "[GitHub] 上传附件至 ${tag}" \
      "$GH_BIN" release upload "$tag" "${files[@]}" \
        --repo "$RELEASE_REPO" \
        --clobber
  else
    log_info "[GitHub] 创建新 Release ${tag} 并上传 ${#files[@]} 个附件..."
    run_with_retry "[GitHub] 创建 Release ${tag}" \
      "$GH_BIN" release create "$tag" "${files[@]}" \
        --repo "$RELEASE_REPO" \
        --title "SubTrack ${tag}" \
        --notes-file "$notes_path" \
        --latest
  fi
}

verify_public_loopback() {
  local tag="v${VERSION}"
  local dist_dir="$1"
  local expected_latest_sha expected_sums_sha
  expected_latest_sha="$(sha256_of "${dist_dir}/latest.json")"
  expected_sums_sha="$(sha256_of "${dist_dir}/SHA256SUMS.txt")"

  log_info "=== 执行三平台无 Token 匿名回环核验 (latest.json sha256=${expected_latest_sha}) ==="

  local platforms=("cnb" "gitee" "github")
  local latest_urls=(
    "https://cnb.cool/${RELEASE_REPO}/-/releases/download/${tag}/latest.json"
    "https://gitee.com/${GITEE_RELEASE_REPO}/releases/download/${tag}/latest.json"
    "https://github.com/${RELEASE_REPO}/releases/download/${tag}/latest.json"
  )
  local sums_urls=(
    "https://cnb.cool/${RELEASE_REPO}/-/releases/download/${tag}/SHA256SUMS.txt"
    "https://gitee.com/${GITEE_RELEASE_REPO}/releases/download/${tag}/SHA256SUMS.txt"
    "https://github.com/${RELEASE_REPO}/releases/download/${tag}/SHA256SUMS.txt"
  )

  local i plat url sums_url dl_latest dl_sums actual_sha
  local failures=0
  for i in "${!platforms[@]}"; do
    plat="${platforms[$i]}"
    url="${latest_urls[$i]}"
    sums_url="${sums_urls[$i]}"
    dl_latest="${SECURE_TMP_DIR}/loopback_${plat}_latest.json"
    dl_sums="${SECURE_TMP_DIR}/loopback_${plat}_SHA256SUMS.txt"

    if ! run_with_retry "[Loopback/${plat}] 匿名下载 latest.json" \
      curl -fsSL -L "$url" -o "$dl_latest"; then
      log_err "[Loopback/${plat}] 直链不可达: ${url}"
      failures=$((failures + 1))
      continue
    fi

    actual_sha="$(sha256_of "$dl_latest")"
    if [[ "$actual_sha" != "$expected_latest_sha" ]]; then
      log_err "[Loopback/${plat}] latest.json SHA256 不一致: expected=${expected_latest_sha}, actual=${actual_sha}"
      failures=$((failures + 1))
      continue
    fi

    dart_verify_json_file "$dl_latest"

    if ! run_with_retry "[Loopback/${plat}] 匿名下载 SHA256SUMS.txt" \
      curl -fsSL -L "$sums_url" -o "$dl_sums"; then
      log_err "[Loopback/${plat}] SHA256SUMS.txt 直链不可达: ${sums_url}"
      failures=$((failures + 1))
      continue
    fi

    if [[ "$(sha256_of "$dl_sums")" != "$expected_sums_sha" ]]; then
      log_err "[Loopback/${plat}] SHA256SUMS.txt 字节哈希不一致"
      failures=$((failures + 1))
      continue
    fi

    log_info "[Loopback/${plat}] 核验通过 (SHA256 一致且 RuleVerifier Ed25519 验签通过): ${url}"
  done

  if [[ "$failures" -gt 0 ]]; then
    log_err "匿名回环核验失败（${failures} 个平台异常），保留 dist/ 与 build/ 以便排查。"
    exit 1
  fi
}

main() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --version)
        [[ $# -ge 2 ]] || { log_err "--version 缺少参数"; exit 2; }
        VERSION="$2"
        shift 2
        ;;
      --build-number)
        [[ $# -ge 2 ]] || { log_err "--build-number 缺少参数"; exit 2; }
        BUILD_NUMBER="$2"
        shift 2
        ;;
      --min-supported-version)
        [[ $# -ge 2 ]] || { log_err "--min-supported-version 缺少参数"; exit 2; }
        MIN_SUPPORTED_VERSION="$2"
        shift 2
        ;;
      --rules-file)
        [[ $# -ge 2 ]] || { log_err "--rules-file 缺少参数"; exit 2; }
        RULES_FILE="$2"
        shift 2
        ;;
      --rules-dir)
        [[ $# -ge 2 ]] || { log_err "--rules-dir 缺少参数"; exit 2; }
        RULES_DIR="$2"
        shift 2
        ;;
      --catalog-file)
        [[ $# -ge 2 ]] || { log_err "--catalog-file 缺少参数"; exit 2; }
        CATALOG_FILE="$2"
        shift 2
        ;;
      --rules-version)
        [[ $# -ge 2 ]] || { log_err "--rules-version 缺少参数"; exit 2; }
        RULES_VERSION="$2"
        shift 2
        ;;
      --notes-file)
        [[ $# -ge 2 ]] || { log_err "--notes-file 缺少参数"; exit 2; }
        NOTES_FILE="$2"
        shift 2
        ;;
      --ios-version)
        [[ $# -ge 2 ]] || { log_err "--ios-version 缺少参数"; exit 2; }
        IOS_VERSION="$2"
        shift 2
        ;;
      --ios-build)
        [[ $# -ge 2 ]] || { log_err "--ios-build 缺少参数"; exit 2; }
        IOS_BUILD="$2"
        shift 2
        ;;
      --ios-testflight-url)
        [[ $# -ge 2 ]] || { log_err "--ios-testflight-url 缺少参数"; exit 2; }
        IOS_TESTFLIGHT_URL="$2"
        shift 2
        ;;
      --pubkey)
        [[ $# -ge 2 ]] || { log_err "--pubkey 缺少参数"; exit 2; }
        EXPECTED_PUBKEY_B64="$2"
        shift 2
        ;;
      --skip-build)
        SKIP_BUILD=1
        shift
        ;;
      --stage-only)
        STAGE_ONLY=1
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        log_err "未知参数: $1（使用 --help 查看用法）"
        exit 2
        ;;
    esac
  done

  if [[ -z "$VERSION" ]]; then
    log_err "必须指定 --version <X.Y.Z>（使用 --help 查看用法）"
    exit 2
  fi
  if [[ "$VERSION" == v* ]]; then
    log_err "--version 请传入不含前导 v 的版本号，例如: --version ${VERSION#v}"
    exit 2
  fi
  if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+([+-][0-9A-Za-z.-]+)?$ ]]; then
    log_err "无效版本号格式: ${VERSION}（期望语义化版本 X.Y.Z）"
    exit 2
  fi
  if [[ -n "$BUILD_NUMBER" && ! "$BUILD_NUMBER" =~ ^[1-9][0-9]*$ ]]; then
    log_err "--build-number 必须为正整数: ${BUILD_NUMBER}"
    exit 2
  fi
  if [[ -n "$RULES_VERSION" && ! "$RULES_VERSION" =~ ^[1-9][0-9]*$ ]]; then
    log_err "--rules-version 必须为单调递增正整数: ${RULES_VERSION}"
    exit 2
  fi

  umask 077
  SECURE_TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/subtrack-release.XXXXXX")"
  chmod 700 "$SECURE_TMP_DIR"

  preflight_checks

  local tag="v${VERSION}"
  local dist_dir="dist/${tag}"
  local notes_path
  notes_path="$(prepare_release_notes)"

  build_and_stage_artifacts "$notes_path"

  if [[ "$STAGE_ONLY" -eq 1 ]]; then
    log_info "--stage-only 完成，已签名产物与 SHA256SUMS.txt 位于: ${dist_dir}"
    exit 0
  fi

  # Create local annotated tag if not yet present, then sync private source repo
  if ! git show-ref --verify --quiet "refs/tags/${tag}"; then
    log_info "创建本地发布 Tag: ${tag}"
    git tag -a "$tag" -m "Release ${tag}"
  fi

  log_info "同步私有源码仓 main 与 ${tag} 至三平台..."
  "${SCRIPT_DIR}/sync-source.sh" --branch main --tag "$tag"

  # Publish to public release repositories: CNB (P1) -> Gitee (P2) -> GitHub (P3)
  publish_to_cnb "$notes_path" "$dist_dir"
  publish_to_gitee "$notes_path" "$dist_dir"
  publish_to_github "$notes_path" "$dist_dir"

  # Post-publish anonymous loopback verification
  verify_public_loopback "$dist_dir"

  if [[ "${SKIP_CLEANUP:-0}" != "1" ]]; then
    log_info "清理临时产物目录 dist/ 与 build/..."
    rm -rf dist/ build/
  else
    log_warn "SKIP_CLEANUP=1，已保留 dist/ 与 build/"
  fi

  log_info "SubTrack ${tag} 三平台发布、Ed25519 内嵌签名与匿名回环核验全部完成！"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
