#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# SubTrack 独立热更新平台识别规则整包发布脚本 (CNB / Gitee / GitHub)
# ==============================================================================
# 组装/规范化 schema: 2 规则整包（含 catalogVersion、publishedAt、platforms 目录与
# planPresets、以及 rules 以 platformId 为键的各平台已签名规则对象字典），通过仓库
# 纯 Dart 工具 tool/sign_rules.dart 对内层单平台规则与外层整包执行双重 Ed25519
# 签名与 RuleVerifier 自验签，原地幂等上传/覆盖到三平台 a1meon/subtrack-releases（Gitee 为 a1meon_admin）
# 当前最新 Release（或 --release-tag 指定 Release）附件中并执行无 Token 匿名回环核验。
# 严禁打印任何 Token / 私钥明文，严禁硬编码本机用户绝对路径。

readonly NAMESPACE="a1meon"
readonly RELEASE_REPO="${NAMESPACE}/subtrack-releases"
# Gitee 命名空间与 CNB / GitHub 不同
readonly GITEE_RELEASE_REPO="a1meon_admin/subtrack-releases"
readonly KEYCHAIN_ACCOUNT="${KEYCHAIN_ACCOUNT:-a1meon}"
readonly KEYCHAIN_ED25519_SERVICE="${KEYCHAIN_ED25519_SERVICE:-subtrack-release-ed25519}"
readonly KEYCHAIN_GITEE_SERVICE="${KEYCHAIN_GITEE_SERVICE:-subtrack-gitee-token}"
readonly RETRY_DELAYS=(2 5 10)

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

REPO_ROOT=""
RULES_VERSION=""
RULES_FILE=""
RULES_DIR=""
CATALOG_FILE=""
RELEASE_TAG=""
EXPECTED_PUBKEY_B64="${RULE_PUBLIC_KEY:-}"
STAGE_OUT_DIR=""

SECURE_TMP_DIR=""
SEED_KEY_FILE=""
DERIVED_PUBKEY_B64=""
GITEE_CURL_CFG=""

usage() {
  cat <<'EOF'
用法:
  scripts/publish-rules.sh --rules-version <N> (--file <rules.json> | --rules-dir <dir>) [选项]

说明:
  独立热更新平台识别规则整包（与 docs/architecture.md §3.3 / §11.2 及
  lib/reader/rule_verifier.dart 100% 对齐）：
  1. 支持输入已是 schema: 2 整包 JSON（--file），或输入单平台规则 JSON（--file），
     或由规则目录（--rules-dir rules/）结合平台目录（assets/platforms.json）组装
     顶层含 schema: 2、catalogVersion、publishedAt、platforms（含 planPresets）与
     rules（以 platformId 为键）的完整规则包
  2. 从 macOS Keychain 读取 32 字节 Base64 Ed25519 私钥种子（subtrack-release-ed25519，
     写入 0600 临时文件，签名后即时覆写清零并删除，绝不打印明文）
  3. 调用仓库纯 Dart 工具 dart run tool/sign_rules.dart 对每个内层单平台规则和外层
     rules-latest.json / rules-v<N>.json 嵌入顶层 "signature"，并立即调用
     dart run tool/sign_rules.dart verify 完成外层与全部内层规则的双重本地自验签断言
  4. 原地幂等上传/覆盖到 CNB (P1)、Gitee (P2)、GitHub (P3) 三家 a1meon/subtrack-releases（Gitee 为 a1meon_admin）
     当前最新 Release（或 --release-tag 指定版本）的附件中（CNB 强制 --ttl 0 永久保留）
  5. 无 Token 匿名 curl -fsSL -L 回环核验三平台直链 SHA256 及外/内层 Ed25519 验签

选项:
  --rules-version <N>     必填：单调递增正整数 catalogVersion（不含前导 v，例如: 1 或 20261217）
  --file <rules.json>     输入整包 JSON 或单平台规则 JSON（与 --rules-dir 二选一）
  --rules-dir <dir>       输入规则目录（例如 rules/，自动组装 schema: 2 整包；与 --file 二选一）
  --catalog-file <path>   可选：平台目录 JSON（默认: assets/platforms.json）
  --release-tag <vX.Y.Z>  可选：指定目标 Release Tag（省略时自动定位三平台当前最新 Release）
  --pubkey <base64>       可选：32 字节原始 Ed25519 公钥 Base64，用于交叉断言私钥匹配
  --stage-only <dir>      可选：仅生成并双层签验 rules-v<N>.json 与 rules-latest.json 到指定目录，不上传远端
  -h, --help              显示本帮助信息

前置 Keychain 要求（与 scripts/publish-release.sh 共用）:
  - subtrack-release-ed25519 (account: a1meon): tool/sign_rules.dart keygen 生成的 32 字节 Base64 私钥种子
  - subtrack-gitee-token     (account: a1meon): Gitee OpenAPI v5 Token
  - 已登录 cnb 与 gh CLI（默认优先 PATH，回退 ${HOME}/.local/bin/）
  运行 scripts/publish-release.sh --help 可查看完整的 Keychain 初始化命令。

示例:
  scripts/publish-rules.sh --rules-version 2 --rules-dir rules/
  scripts/publish-rules.sh --rules-version 3 --file /tmp/rules-bundle.json --release-tag v1.0.0
EOF
}

log_info() {
  printf '[publish-rules] %s\n' "$*"
}

log_warn() {
  printf '[publish-rules][WARN] %s\n' "$*" >&2
}

log_err() {
  printf '[publish-rules][ERROR] %s\n' "$*" >&2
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
  log_err "无法从 macOS Keychain 读取条目 service='${service}'（account='${KEYCHAIN_ACCOUNT}'）。"
  exit 1
}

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
    sys.stderr.write("[publish-rules][ERROR] Ed25519 私钥种子为空。\n")
    sys.exit(1)

try:
    seed = base64.b64decode(text, validate=True)
except Exception:
    sys.stderr.write("[publish-rules][ERROR] Ed25519 私钥种子不是合法 Base64（需为 tool/sign_rules.dart keygen 生成的 32 字节原始种子 Base64）。\n")
    sys.exit(1)

if len(seed) != 32:
    sys.stderr.write(f"[publish-rules][ERROR] Ed25519 私钥种子长度必须为 32 字节（当前 {len(seed)} 字节）。\n")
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
    log_err "Keychain 私钥推导出的公钥与指定 --pubkey / RULE_PUBLIC_KEY 不匹配！"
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
      log_err "tool/sign_rules.dart (RuleVerifier) 验签失败: ${target_file}"
      exit 1
    fi
  )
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
    sys.stderr.write("[publish-rules][ERROR] 规则整包缺少有效的 rules 字典\n")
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

assemble_and_sign_rules_bundle() {
  local out_latest="$1"
  local out_versioned="$2"
  local published_at
  published_at="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"

  local inner_dir="${SECURE_TMP_DIR}/rules_inner"
  local catalog_meta="${SECURE_TMP_DIR}/rules_catalog_meta.json"
  mkdir -p "$inner_dir"

  python3 - "$RULES_FILE" "$RULES_DIR" "$CATALOG_FILE" "$RULES_VERSION" "$published_at" "$inner_dir" "$catalog_meta" <<'PYEOF'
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
        sys.stderr.write("[publish-rules][ERROR] --file 必须是 JSON 对象\n")
        sys.exit(1)
    if "rules" in src_doc and isinstance(src_doc["rules"], dict):
        if isinstance(src_doc.get("platforms"), list):
            platforms_list = [normalize_platform_entry(p) for p in src_doc["platforms"] if isinstance(p, dict)]
        else:
            platforms_list = base_platforms
        for pid, r_obj in sorted(src_doc["rules"].items()):
            if not isinstance(r_obj, dict):
                sys.stderr.write(f"[publish-rules][ERROR] rules.{pid} 必须是 JSON 对象\n")
                sys.exit(1)
            rules_map[str(pid)] = r_obj
    elif "platformId" in src_doc:
        pid = str(src_doc["platformId"])
        rules_map[pid] = src_doc
        platforms_list = base_platforms
    else:
        sys.stderr.write("[publish-rules][ERROR] 无法识别 --file 结构（需为含 rules 字典的整包或含 platformId 的单平台规则）\n")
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

by_pid = {p.get("platformId"): p for p in platforms_list if isinstance(p.get("platformId"), str)}
for pid, r_obj in sorted(rules_map.items()):
    if pid in by_pid and isinstance(r_obj.get("version"), int):
        by_pid[pid]["ruleVersion"] = r_obj["version"]
    (inner_dir / f"{pid}.json").write_text(json.dumps(r_obj, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

meta = {
    "schema": 2,
    "catalogVersion": catalog_ver,
    "publishedAt": published_at,
    "platforms": platforms_list,
    "ruleIds": sorted(rules_map.keys()),
}
pathlib.Path(meta_out_s).write_text(json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
PYEOF

  # Sign & verify every inner platform rule via tool/sign_rules.dart
  local rf count=0
  while IFS= read -r rf; do
    [[ -f "$rf" ]] || continue
    dart_sign_json_inplace "$rf"
    dart_verify_json_file "$rf"
    count=$((count + 1))
  done < <(LC_ALL=C find "$inner_dir" -maxdepth 1 -name '*.json' -type f | LC_ALL=C sort)
  log_info "已完成 ${count} 份内层单平台规则的 Ed25519 签名与自验签。"

  # Assemble outer schema:2 bundle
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

  # Sign outer bundle & wipe ephemeral seed immediately
  dart_sign_json_inplace "$out_latest"
  secure_wipe_file "$SEED_KEY_FILE"
  SEED_KEY_FILE=""
  log_info "外层整包签名完成，临时私钥种子文件已即时覆写擦除。"

  # Double-layer verification: outer bundle + every embedded inner platform rule
  verify_rules_bundle_double_layer "$out_latest"

  cp "$out_latest" "$out_versioned"
  verify_rules_bundle_double_layer "$out_versioned"
  log_info "整包与内层规则双重 Ed25519 本地自验签全部通过！"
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
    sys.stderr.write("[publish-rules][ERROR] Keychain 中的 subtrack-gitee-token 为空。\n")
    sys.exit(1)
safe = tok.replace("\\", "\\\\").replace('"', '\\"')
pathlib.Path(sys.argv[2]).write_text(f'header = "Authorization: token {safe}"\n', encoding="utf-8")
PYEOF
  secure_wipe_file "$raw_token_file"
}

cnb_upload_asset() {
  local release_id="$1"
  local file_path="$2"
  local asset_name size resp upload_url verify_url upload_token asset_path

  asset_name="$(basename "$file_path")"
  size="$(file_size_of "$file_path")"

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
    log_err "[CNB] 获取上传地址失败: ${asset_name}"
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

  run_with_retry "[CNB] 上传规则附件 ${asset_name}" \
    curl -fsSL -X PUT --upload-file "$file_path" "$upload_url" -o /dev/null

  run_with_retry "[CNB] 确认规则附件永久保留 ${asset_name}" \
    "$CNB_BIN" releases post-release-asset-upload-confirmation \
      --repo "$RELEASE_REPO" \
      --release-id "$release_id" \
      --upload-token "$upload_token" \
      --asset-path "$asset_path" \
      --ttl 0 >/dev/null

  log_info "[CNB] 已覆盖上传并永久确认 (--ttl 0): ${asset_name}"
}

upload_to_cnb() {
  local files=("$@")
  local rel_json release_id resolved_tag

  if [[ -n "$RELEASE_TAG" ]]; then
    rel_json="$("$CNB_BIN" releases get-release-by-tag --repo "$RELEASE_REPO" --tag "$RELEASE_TAG")"
  else
    rel_json="$("$CNB_BIN" releases get-latest-release --repo "$RELEASE_REPO")"
  fi

  release_id="$(printf '%s' "$rel_json" | jq -r '.id // empty')"
  resolved_tag="$(printf '%s' "$rel_json" | jq -r '.tag_name // empty')"
  if [[ -z "$release_id" || -z "$resolved_tag" ]]; then
    log_err "[CNB] 无法获取目标 Release（请确认 ${RELEASE_REPO} 已有 Release 或 --release-tag 正确）"
    exit 1
  fi

  log_info "=== [P1] CNB 目标 Release: ${resolved_tag} (id=${release_id}) ==="
  local f
  for f in "${files[@]}"; do
    cnb_upload_asset "$release_id" "$f"
  done

  CNB_RESOLVED_TAG="$resolved_tag"
}

upload_to_gitee() {
  local files=("$@")
  local api_base="https://gitee.com/api/v5/repos/${GITEE_RELEASE_REPO}"
  local rel_json release_id resolved_tag

  init_gitee_curl_config

  if [[ -n "$RELEASE_TAG" ]]; then
    rel_json="$(curl -fsSL -K "$GITEE_CURL_CFG" "${api_base}/releases/tags/${RELEASE_TAG}")"
  else
    rel_json="$(curl -fsSL -K "$GITEE_CURL_CFG" "${api_base}/releases/latest")"
  fi

  release_id="$(printf '%s' "$rel_json" | jq -r '.id // empty')"
  resolved_tag="$(printf '%s' "$rel_json" | jq -r '.tag_name // empty')"
  if [[ -z "$release_id" || -z "$resolved_tag" ]]; then
    log_err "[Gitee] 无法获取目标 Release（请确认 ${GITEE_RELEASE_REPO} 已有 Release 或 --release-tag 正确）"
    exit 1
  fi

  log_info "=== [P2] Gitee 目标 Release: ${resolved_tag} (id=${release_id}) ==="

  local existing_files_json
  existing_files_json="$(curl -fsSL -K "$GITEE_CURL_CFG" \
    "${api_base}/releases/${release_id}/attach_files" || echo '[]')"

  local f fname old_id
  for f in "${files[@]}"; do
    fname="$(basename "$f")"
    old_id="$(printf '%s' "$existing_files_json" | jq -r --arg name "$fname" '.[] | select(.name == $name) | .id' | head -n 1)"
    if [[ -n "$old_id" ]]; then
      log_info "[Gitee] 删除已有同名附件以实现幂等覆盖: ${fname} (attach_id=${old_id})"
      curl -fsSL -K "$GITEE_CURL_CFG" -X DELETE \
        "${api_base}/releases/${release_id}/attach_files/${old_id}" -o /dev/null
    fi
    run_with_retry "[Gitee] 上传规则附件 ${fname}" \
      curl -fsSL -K "$GITEE_CURL_CFG" -X POST \
        -F "file=@${f}" \
        "${api_base}/releases/${release_id}/attach_files" -o /dev/null
    log_info "[Gitee] 已覆盖上传: ${fname}"
  done

  secure_wipe_file "$GITEE_CURL_CFG"
  GITEE_CURL_CFG=""
  GITEE_RESOLVED_TAG="$resolved_tag"
}

upload_to_github() {
  local files=("$@")
  local resolved_tag=""

  if [[ -n "$RELEASE_TAG" ]]; then
    resolved_tag="$RELEASE_TAG"
    "$GH_BIN" release view "$resolved_tag" --repo "$RELEASE_REPO" >/dev/null
  else
    resolved_tag="$("$GH_BIN" release view --repo "$RELEASE_REPO" --json tagName -q '.tagName')"
  fi

  if [[ -z "$resolved_tag" ]]; then
    log_err "[GitHub] 无法获取目标 Release Tag"
    exit 1
  fi

  log_info "=== [P3] GitHub 目标 Release: ${resolved_tag} ==="
  run_with_retry "[GitHub] 幂等覆盖上传规则包至 ${resolved_tag}" \
    "$GH_BIN" release upload "$resolved_tag" "${files[@]}" \
      --repo "$RELEASE_REPO" \
      --clobber

  GITHUB_RESOLVED_TAG="$resolved_tag"
}

verify_public_loopback() {
  local stage_dir="$1"
  local versioned_name="rules-v${RULES_VERSION}.json"
  local latest_name="rules-latest.json"
  local check_names=("$versioned_name" "$latest_name")

  log_info "=== 执行三平台无 Token 匿名回环核验 ==="

  local platforms=("cnb" "gitee" "github")
  local tags=("$CNB_RESOLVED_TAG" "$GITEE_RESOLVED_TAG" "$GITHUB_RESOLVED_TAG")
  local failures=0
  local i plat tag fname url dl_file expected_sha actual_sha

  for i in "${!platforms[@]}"; do
    plat="${platforms[$i]}"
    tag="${tags[$i]}"

    for fname in "${check_names[@]}"; do
      case "$plat" in
        cnb)    url="https://cnb.cool/${RELEASE_REPO}/-/releases/download/${tag}/${fname}" ;;
        gitee)  url="https://gitee.com/${GITEE_RELEASE_REPO}/releases/download/${tag}/${fname}" ;;
        github) url="https://github.com/${RELEASE_REPO}/releases/download/${tag}/${fname}" ;;
      esac

      dl_file="${SECURE_TMP_DIR}/lb_${plat}_${fname}"
      expected_sha="$(sha256_of "${stage_dir}/${fname}")"

      if ! run_with_retry "[Loopback/${plat}] 匿名下载 ${fname}" \
        curl -fsSL -L "$url" -o "$dl_file"; then
        log_err "[Loopback/${plat}] 直链不可达: ${url}"
        failures=$((failures + 1))
        continue
      fi

      actual_sha="$(sha256_of "$dl_file")"
      if [[ "$actual_sha" != "$expected_sha" ]]; then
        log_err "[Loopback/${plat}] ${fname} SHA256 不一致: expected=${expected_sha}, actual=${actual_sha}"
        failures=$((failures + 1))
        continue
      fi

      verify_rules_bundle_double_layer "$dl_file"
    done

    log_info "[Loopback/${plat}] 核验通过 (tag=${tag}, rules-v${RULES_VERSION}.json 与 rules-latest.json SHA256 一致且双层 RuleVerifier 验签通过)。"
  done

  if [[ "$failures" -gt 0 ]]; then
    log_err "规则包匿名回环核验失败（共 ${failures} 处异常）。"
    exit 1
  fi
}

main() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --rules-version)
        [[ $# -ge 2 ]] || { log_err "--rules-version 缺少参数"; exit 2; }
        RULES_VERSION="$2"
        shift 2
        ;;
      --file)
        [[ $# -ge 2 ]] || { log_err "--file 缺少参数"; exit 2; }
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
      --release-tag)
        [[ $# -ge 2 ]] || { log_err "--release-tag 缺少参数"; exit 2; }
        RELEASE_TAG="$2"
        shift 2
        ;;
      --pubkey)
        [[ $# -ge 2 ]] || { log_err "--pubkey 缺少参数"; exit 2; }
        EXPECTED_PUBKEY_B64="$2"
        shift 2
        ;;
      --stage-only)
        [[ $# -ge 2 ]] || { log_err "--stage-only 缺少输出目录参数"; exit 2; }
        STAGE_OUT_DIR="$2"
        shift 2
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

  if [[ -z "$RULES_VERSION" ]]; then
    log_err "必须指定 --rules-version <N>（使用 --help 查看用法）"
    exit 2
  fi
  if [[ "$RULES_VERSION" == v* ]]; then
    log_err "--rules-version 请传入不含前导 v 的单调递增正整数，例如: --rules-version ${RULES_VERSION#v}"
    exit 2
  fi
  if [[ ! "$RULES_VERSION" =~ ^[1-9][0-9]*$ ]]; then
    log_err "无效规则版本号: ${RULES_VERSION}（catalogVersion 须为正整数，如 1 或 20261217）"
    exit 2
  fi
  if [[ -n "$RULES_FILE" && -n "$RULES_DIR" ]]; then
    log_err "--file 与 --rules-dir 不可同时指定"
    exit 2
  fi
  if [[ -z "$RULES_FILE" && -z "$RULES_DIR" ]]; then
    log_err "必须指定 --file <rules.json> 或 --rules-dir <dir>（使用 --help 查看用法）"
    exit 2
  fi
  if [[ -n "$RULES_FILE" && ! -f "$RULES_FILE" ]]; then
    log_err "规则文件不存在: ${RULES_FILE}"
    exit 1
  fi
  if [[ -n "$RULES_DIR" && ! -d "$RULES_DIR" ]]; then
    log_err "规则目录不存在: ${RULES_DIR}"
    exit 1
  fi

  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    log_err "请在 SubTrack Git 仓库内执行本脚本（需调用 tool/sign_rules.dart）"
    exit 1
  fi
  REPO_ROOT="$(git rev-parse --show-toplevel)"
  [[ -f "${REPO_ROOT}/tool/sign_rules.dart" ]] || { log_err "缺少仓库签名工具: ${REPO_ROOT}/tool/sign_rules.dart"; exit 1; }
  if [[ -z "$CATALOG_FILE" && -f "${REPO_ROOT}/assets/platforms.json" ]]; then
    CATALOG_FILE="${REPO_ROOT}/assets/platforms.json"
  fi

  require_cmd curl
  require_cmd jq
  require_cmd shasum
  require_cmd security
  require_cmd python3
  require_cmd "$DART_BIN"
  if [[ -z "$STAGE_OUT_DIR" ]]; then
    require_cmd "$CNB_BIN"
    require_cmd "$GH_BIN"
  fi

  if [[ -n "$RULES_FILE" ]]; then
    jq empty "$RULES_FILE" >/dev/null 2>&1 || { log_err "输入规则文件不是合法 JSON: ${RULES_FILE}"; exit 1; }
  fi

  if [[ -z "${SUBTRACK_SIGNING_KEY_FILE:-}" ]]; then
    if ! security find-generic-password -a "$KEYCHAIN_ACCOUNT" -s "$KEYCHAIN_ED25519_SERVICE" >/dev/null 2>&1 \
       && ! security find-generic-password -s "$KEYCHAIN_ED25519_SERVICE" >/dev/null 2>&1; then
      log_err "Keychain 中未找到 Ed25519 私钥种子条目 '${KEYCHAIN_ED25519_SERVICE}'。"
      exit 1
    fi
  fi
  if [[ -z "$STAGE_OUT_DIR" ]]; then
    if ! security find-generic-password -a "$KEYCHAIN_ACCOUNT" -s "$KEYCHAIN_GITEE_SERVICE" >/dev/null 2>&1 \
       && ! security find-generic-password -s "$KEYCHAIN_GITEE_SERVICE" >/dev/null 2>&1; then
      log_err "Keychain 中未找到 Gitee Token 条目 '${KEYCHAIN_GITEE_SERVICE}'。"
      exit 1
    fi
  fi

  umask 077
  SECURE_TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/subtrack-rules.XXXXXX")"
  chmod 700 "$SECURE_TMP_DIR"

  local stage_dir="${SECURE_TMP_DIR}/stage"
  mkdir -p "$stage_dir"

  local rules_versioned="${stage_dir}/rules-v${RULES_VERSION}.json"
  local rules_latest="${stage_dir}/rules-latest.json"

  load_ed25519_seed_and_pubkey
  assemble_and_sign_rules_bundle "$rules_latest" "$rules_versioned"

  if [[ -n "$STAGE_OUT_DIR" ]]; then
    mkdir -p "$STAGE_OUT_DIR"
    cp "$rules_versioned" "${STAGE_OUT_DIR}/rules-v${RULES_VERSION}.json"
    cp "$rules_latest" "${STAGE_OUT_DIR}/rules-latest.json"
    log_info "--stage-only 完成，双层已签名规则包已输出至: ${STAGE_OUT_DIR}"
    exit 0
  fi

  local upload_files=(
    "$rules_versioned"
    "$rules_latest"
  )

  CNB_RESOLVED_TAG=""
  GITEE_RESOLVED_TAG=""
  GITHUB_RESOLVED_TAG=""

  upload_to_cnb "${upload_files[@]}"
  upload_to_gitee "${upload_files[@]}"
  upload_to_github "${upload_files[@]}"

  if [[ "$CNB_RESOLVED_TAG" != "$GITEE_RESOLVED_TAG" || "$CNB_RESOLVED_TAG" != "$GITHUB_RESOLVED_TAG" ]]; then
    log_warn "注意：三平台目标 Release Tag 不完全一致 (CNB=${CNB_RESOLVED_TAG}, Gitee=${GITEE_RESOLVED_TAG}, GitHub=${GITHUB_RESOLVED_TAG})"
  fi

  verify_public_loopback "$stage_dir"

  log_info "规则整包 rules-v${RULES_VERSION}.json 与 rules-latest.json 已完成三平台幂等更新与匿名回环核验！"
}

main "$@"
