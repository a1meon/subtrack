#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# SubTrack 私有源码仓三端安全同步推送脚本 (CNB -> Gitee -> GitHub)
# ==============================================================================
# 严禁 --mirror / --all，严禁推送 refs/orca/checkpoints/* 与临时开发分支，
# 严禁打印任何 Token / 私钥明文。

readonly NAMESPACE="a1meon"
readonly GITEE_NAMESPACE="a1meon_admin" # Gitee 命名空间与 CNB / GitHub 不同
readonly SOURCE_REPO="subtrack"

readonly REMOTE_CNB_URL="https://cnb.cool/${NAMESPACE}/${SOURCE_REPO}.git"
readonly REMOTE_GITEE_URL="https://gitee.com/${GITEE_NAMESPACE}/${SOURCE_REPO}.git"
readonly REMOTE_GITHUB_URL="https://github.com/${NAMESPACE}/${SOURCE_REPO}.git"

readonly DEFAULT_REMOTES=("cnb" "gitee" "github")
readonly RETRY_DELAYS=(2 5 10)

BRANCH="main"
TAGS=()
SELECTED_REMOTES=()
DRY_RUN=0

usage() {
  cat <<'EOF'
用法:
  scripts/sync-source.sh [选项]

说明:
  将私有源码仓的指定分支（默认 main）与可选指定 Tag，按
  cnb -> gitee -> github 顺序安全同步至三平台私有源码仓（a1meon/subtrack，Gitee 为 a1meon_admin/subtrack）。
  - 幂等检查并配置 cnb / gitee / github 三个显式 git remote URL
  - 硬编码禁止 --mirror 与 --all，绝不推送 refs/orca/checkpoints/* 与临时分支
  - 推送前强制执行 Pre-push Secret Guard（树敏感文件检查 + 提交内容密钥扫描）
  - 每个平台支持最多 3 次指数退避重试（2s / 5s / 10s），单平台失败不中断其余平台

选项:
  --branch <name>    要同步的本地分支名（默认: main）
  --tag <tag>        要同步的本地 Tag（可重复指定，例如: --tag v1.0.0）
  --remote <name>    仅同步指定远端（cnb | gitee | github，可重复指定）
  --dry-run          仅执行门禁扫描与计划演练，不修改 git remote 也不执行 git push
  -h, --help         显示本帮助信息

示例:
  scripts/sync-source.sh
  scripts/sync-source.sh --branch main --tag v1.0.0
  scripts/sync-source.sh --dry-run --branch main
EOF
}

log_info() {
  printf '[sync-source] %s\n' "$*"
}

log_warn() {
  printf '[sync-source][WARN] %s\n' "$*" >&2
}

log_err() {
  printf '[sync-source][ERROR] %s\n' "$*" >&2
}

remote_url_for() {
  case "$1" in
    cnb)    printf '%s\n' "$REMOTE_CNB_URL" ;;
    gitee)  printf '%s\n' "$REMOTE_GITEE_URL" ;;
    github) printf '%s\n' "$REMOTE_GITHUB_URL" ;;
    *)
      log_err "未知远端名称: $1（仅允许 cnb / gitee / github）"
      exit 2
      ;;
  esac
}

validate_branch_name() {
  local b="$1"
  if [[ -z "$b" ]]; then
    log_err "分支名不能为空"
    exit 2
  fi
  if [[ "$b" == *"*"* || "$b" == *":"* || "$b" == *" "* ]]; then
    log_err "禁止使用通配符、refspec 或空白分支名: $b"
    exit 2
  fi
  case "$b" in
    refs/orca/*|orca/*|checkpoints/*|tmp/*|temp/*|wip/*)
      log_err "安全拦截：禁止同步 Orca 检查点或临时开发分支: $b"
      exit 2
      ;;
  esac
  if ! git check-ref-format "refs/heads/${b}" >/dev/null 2>&1; then
    log_err "非法分支名: $b"
    exit 2
  fi
  if ! git show-ref --verify --quiet "refs/heads/${b}"; then
    log_err "本地分支不存在: refs/heads/${b}"
    exit 2
  fi
}

validate_tag_name() {
  local t="$1"
  if [[ -z "$t" ]]; then
    log_err "Tag 名称不能为空"
    exit 2
  fi
  if [[ "$t" == *"*"* || "$t" == *":"* || "$t" == *" "* ]]; then
    log_err "禁止使用通配符或 refspec Tag: $t"
    exit 2
  fi
  case "$t" in
    refs/orca/*|orca/*)
      log_err "安全拦截：禁止同步 Orca 内部引用: $t"
      exit 2
      ;;
  esac
  if ! git check-ref-format "refs/tags/${t}" >/dev/null 2>&1; then
    log_err "非法 Tag 名称: $t"
    exit 2
  fi
  if ! git show-ref --verify --quiet "refs/tags/${t}"; then
    log_err "本地 Tag 不存在: refs/tags/${t}"
    exit 2
  fi
}

ensure_remote_configured() {
  local name="$1"
  local expected_url="$2"
  local current_url=""

  if git remote get-url "$name" >/dev/null 2>&1; then
    current_url="$(git remote get-url "$name")"
    if [[ "$current_url" == "$expected_url" ]]; then
      log_info "Remote '${name}' URL 已就绪: ${expected_url}"
      return 0
    fi
    if [[ "$DRY_RUN" -eq 1 ]]; then
      log_info "[dry-run] 将更新 remote '${name}' URL -> ${expected_url}"
      return 0
    fi
    git remote set-url "$name" "$expected_url"
    log_info "已更新 remote '${name}' URL -> ${expected_url}"
  else
    if [[ "$DRY_RUN" -eq 1 ]]; then
      log_info "[dry-run] 将新增 remote '${name}' -> ${expected_url}"
      return 0
    fi
    git remote add "$name" "$expected_url"
    log_info "已新增 remote '${name}' -> ${expected_url}"
  fi
}

run_pre_push_secret_guard() {
  local refs_to_check=("refs/heads/${BRANCH}")
  local t
  if [[ "${#TAGS[@]}" -gt 0 ]]; then
    for t in "${TAGS[@]}"; do
      refs_to_check+=("refs/tags/${t}")
    done
  fi

  log_info "执行 Pre-push Secret Guard（树敏感文件检查 + 提交历史密钥扫描）..."

  # 1. Tree check: ensure no local secrets / certs / keys are tracked
  local ref
  local tree_violations=0
  for ref in "${refs_to_check[@]}"; do
    while IFS= read -r path; do
      [[ -z "$path" ]] && continue
      # Explicitly allow example templates
      case "$path" in
        .env.example|*/.env.example|config/supabase.example.json|lib/env/env.example.json|*dart_defines*.example.json)
          continue
          ;;
      esac

      case "$path" in
        config/supabase.local.json|config/supabase.*.json|lib/env/env*.json|*dart_defines*.json|.env|.env.*|*/.env|*/.env.*|*.p12|*.pfx|*.key|*.pem|*.jks|*.keystore|*.sig.priv|*.mobileprovision|*.provisionprofile)
          log_err "Secret Guard 命中：引用 '${ref}' 的树中追踪了禁止提交的敏感文件: ${path}"
          tree_violations=$((tree_violations + 1))
          ;;
      esac
    done < <(git ls-tree -r --name-only "$ref")
  done

  if [[ "$tree_violations" -gt 0 ]]; then
    log_err "Pre-push Secret Guard 拦截：发现 ${tree_violations} 个敏感文件被追踪，已中止所有推送！"
    exit 1
  fi

  # 2. Commit diff scan: detect private keys and real Supabase secret/publishable keys
  #    Never print matched secret text to stdout/stderr.
  if ! command -v python3 >/dev/null 2>&1; then
    log_err "缺少 python3，无法执行 Pre-push Secret Guard 内容扫描"
    exit 1
  fi

  python3 - "${refs_to_check[@]}" <<'PYEOF'
import re
import subprocess
import sys

refs = sys.argv[1:]

# Assemble patterns dynamically so this script does not self-match when scanned.
pat_private_key = re.compile(r"BEGIN\s+(?:[A-Z0-9]+\s+)*" + r"PRIVATE\s+KEY")
pat_sb_secret = re.compile(r"sb_" + r"secret_[A-Za-z0-9_-]{8,}")
pat_sb_publishable = re.compile(r"sb_" + r"publishable_[A-Za-z0-9_-]{8,}")

placeholder_re = re.compile(
    r"(replace_me|example|placeholder|dummy|your_|changeme|sample|xxx|test_key|<[^>]+>)",
    re.IGNORECASE,
)

# Collect unique commits reachable from the refs being pushed.
rev_cmd = ["git", "rev-list", "--no-merges", *refs]
rev_proc = subprocess.run(rev_cmd, capture_output=True, text=True, check=True)
commits = [c.strip() for c in rev_proc.stdout.splitlines() if c.strip()]

violations = []

if commits:
    log_cmd = ["git", "log", "-p", "--no-color", "--no-ext-diff", *refs]
    proc = subprocess.Popen(
        log_cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        errors="replace",
    )
    current_commit = ""
    current_file = ""
    assert proc.stdout is not None
    for raw_line in proc.stdout:
        line = raw_line.rstrip("\r\n")
        if line.startswith("commit "):
            current_commit = line.split()[1][:12]
            continue
        if line.startswith("+++ b/"):
            current_file = line[6:]
            continue
        if not line.startswith("+") or line.startswith("+++"):
            continue
        body = line[1:]

        if pat_private_key.search(body):
            violations.append((current_commit, current_file, "PRIVATE_KEY_BLOCK"))
            continue

        if pat_sb_secret.search(body) and not placeholder_re.search(body):
            violations.append((current_commit, current_file, "SUPABASE_SECRET_KEY"))
            continue

        if pat_sb_publishable.search(body) and not placeholder_re.search(body):
            violations.append((current_commit, current_file, "SUPABASE_PUBLISHABLE_KEY"))
            continue

    stderr_out = proc.stderr.read() if proc.stderr else ""
    rc = proc.wait()
    if rc != 0:
        sys.stderr.write(f"[sync-source][ERROR] git log 扫描失败 (exit={rc}): {stderr_out.strip()}\n")
        sys.exit(1)

# Deduplicate while preserving order
seen = set()
unique_violations = []
for item in violations:
    if item not in seen:
        seen.add(item)
        unique_violations.append(item)

if unique_violations:
    sys.stderr.write(
        f"[sync-source][ERROR] Pre-push Secret Guard 拦截：在待推送提交中发现 {len(unique_violations)} 处疑似密钥（已脱敏，不打印明文）：\n"
    )
    for sha, fpath, rule in unique_violations[:50]:
        sys.stderr.write(f"  - commit={sha} file={fpath} rule={rule}\n")
    if len(unique_violations) > 50:
        sys.stderr.write(f"  ... 其余 {len(unique_violations) - 50} 处已省略\n")
    sys.exit(1)

print("[sync-source] Pre-push Secret Guard 通过（树文件与提交历史均未命中敏感凭据）。")
PYEOF
}

sanitize_git_output() {
  # Strip any accidental embedded basic-auth credentials in URLs before displaying
  sed -E 's#(https?://)[^/@[:space:]]+@#\1***@#g'
}

push_to_remote() {
  local remote="$1"
  shift
  local refspecs=("$@")
  local max_retries="${#RETRY_DELAYS[@]}"
  local attempt=0
  local output=""
  local rc=0

  if [[ "$DRY_RUN" -eq 1 ]]; then
    log_info "[dry-run] 将执行: git push ${remote} ${refspecs[*]}"
    return 0
  fi

  while true; do
    attempt=$((attempt + 1))
    log_info "推送到 ${remote} (尝试 ${attempt}/$((max_retries + 1))): ${refspecs[*]}"

    set +e
    output="$(GIT_TERMINAL_PROMPT=0 git push "$remote" "${refspecs[@]}" 2>&1)"
    rc=$?
    set -e

    if [[ "$rc" -eq 0 ]]; then
      if [[ -n "$output" ]]; then
        printf '%s\n' "$output" | sanitize_git_output | sed "s/^/  [${remote}] /"
      fi
      log_info "远端 ${remote} 推送成功。"
      return 0
    fi

    if [[ -n "$output" ]]; then
      printf '%s\n' "$output" | sanitize_git_output | sed "s/^/  [${remote}] /" >&2
    fi

    if [[ "$attempt" -le "$max_retries" ]]; then
      local delay="${RETRY_DELAYS[$((attempt - 1))]}"
      log_warn "远端 ${remote} 推送失败 (exit=${rc})，${delay}s 后进行第 ${attempt}/${max_retries} 次重试..."
      sleep "$delay"
    else
      log_err "远端 ${remote} 在重试 ${max_retries} 次后仍推送失败（可能未建仓、网络断流或凭据未就绪）。"
      return 1
    fi
  done
}

main() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --branch)
        [[ $# -ge 2 ]] || { log_err "--branch 缺少参数"; exit 2; }
        BRANCH="$2"
        shift 2
        ;;
      --tag)
        [[ $# -ge 2 ]] || { log_err "--tag 缺少参数"; exit 2; }
        TAGS+=("$2")
        shift 2
        ;;
      --remote)
        [[ $# -ge 2 ]] || { log_err "--remote 缺少参数"; exit 2; }
        remote_url_for "$2" >/dev/null
        SELECTED_REMOTES+=("$2")
        shift 2
        ;;
      --dry-run)
        DRY_RUN=1
        shift
        ;;
      --mirror|--all)
        log_err "安全策略硬编码禁止使用 ${1}！请显式指定 --branch 与可选 --tag。"
        exit 2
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

  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    log_err "当前目录不是 Git 仓库"
    exit 1
  fi

  validate_branch_name "$BRANCH"
  local t
  if [[ "${#TAGS[@]}" -gt 0 ]]; then
    for t in "${TAGS[@]}"; do
      validate_tag_name "$t"
    done
  fi

  # Build ordered remote list preserving cnb -> gitee -> github priority
  local remotes_to_push=()
  if [[ "${#SELECTED_REMOTES[@]}" -eq 0 ]]; then
    remotes_to_push=("${DEFAULT_REMOTES[@]}")
  else
    local r sel
    for r in "${DEFAULT_REMOTES[@]}"; do
      for sel in "${SELECTED_REMOTES[@]}"; do
        if [[ "$r" == "$sel" ]]; then
          remotes_to_push+=("$r")
          break
        fi
      done
    done
  fi

  # 1. Pre-push Secret Guard (must run before any remote mutation or push)
  run_pre_push_secret_guard

  # 2. Idempotently configure remotes
  local remote url
  for remote in "${remotes_to_push[@]}"; do
    url="$(remote_url_for "$remote")"
    ensure_remote_configured "$remote" "$url"
  done

  # 3. Build explicit refspecs (never --mirror / --all, never refs/orca/*)
  local refspecs=("refs/heads/${BRANCH}:refs/heads/${BRANCH}")
  if [[ "${#TAGS[@]}" -gt 0 ]]; then
    for t in "${TAGS[@]}"; do
      refspecs+=("refs/tags/${t}:refs/tags/${t}")
    done
  fi

  # 4. Push in cnb -> gitee -> github order, collecting per-platform results
  local statuses=()
  local failed_remotes=()
  for remote in "${remotes_to_push[@]}"; do
    if push_to_remote "$remote" "${refspecs[@]}"; then
      if [[ "$DRY_RUN" -eq 1 ]]; then
        statuses+=("DRY-RUN")
      else
        statuses+=("OK")
      fi
    else
      statuses+=("FAILED")
      failed_remotes+=("$remote")
    fi
  done

  # 5. Summary table
  printf '\n'
  printf '%s\n' '=============================================================================='
  printf '三平台私有源码仓同步汇总 (branch=%s' "$BRANCH"
  if [[ "${#TAGS[@]}" -gt 0 ]]; then
    printf ', tags=%s' "${TAGS[*]}"
  fi
  printf ')\n'
  printf '%s\n' '------------------------------------------------------------------------------'
  printf '%-10s %-10s %s\n' "PLATFORM" "STATUS" "REMOTE URL"
  printf '%s\n' '------------------------------------------------------------------------------'
  local i
  for i in "${!remotes_to_push[@]}"; do
    remote="${remotes_to_push[$i]}"
    url="$(remote_url_for "$remote")"
    printf '%-10s %-10s %s\n' "$remote" "${statuses[$i]}" "$url"
  done
  printf '%s\n' '=============================================================================='

  if [[ "${#failed_remotes[@]}" -gt 0 ]]; then
    log_err "以下平台未完成同步: ${failed_remotes[*]}"
    log_err "请检查对应平台仓库是否已创建及本机 Git 凭据/网络状态后重新运行本脚本（完全幂等）。"
    exit 1
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    log_info "Dry-run 演练完成，未修改 remote 也未执行实际推送。"
  else
    log_info "所有目标平台源码同步完成。"
  fi
}

main "$@"
