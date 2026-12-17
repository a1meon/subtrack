# rules/

Reader rule source JSON files (format in [docs/architecture.md §3.3](../docs/architecture.md#33-读取规则-json-格式v1) and `plugins/session_webview/lib/src/session_webview_client.dart`).

> **Important**: All three files below are **drafts written from public information only**. No real accounts were registered, logged in, or inspected. Every unverified URL, JSONPath, CSS selector and enum value is listed below and inside each file's `unverifiedFields` array so the user can verify them during real-device login integration.

## Signing & Verification (Ed25519)

Private signing keys **never** enter this repository. Only the 32-byte Base64 public key is configured at build time via `--dart-define=RULE_PUBLIC_KEY=<base64>` (see `config/supabase.example.json`).

```sh
# 1. Generate a maintainer keypair OUTSIDE the repository
dart run tool/sign_rules.dart keygen --out ~/.config/subtrack/rule.key

# 2. Sign a rule file (or index.json) before uploading to Supabase Storage `reader-rules/`
dart run tool/sign_rules.dart sign rules/chatgpt.json --key ~/.config/subtrack/rule.key

# 3. Verify locally
dart run tool/sign_rules.dart verify rules/chatgpt.json --pubkey <BASE64_PUBLIC_KEY>
```

Remote rules and cached remote rules that fail Ed25519 verification are **never loaded**; the failure is logged with redaction and `RuleStore` falls back to the bundled copy.

---

## Per-Platform Draft Verification Checklist

### 1. ChatGPT (`rules/chatgpt.json`)

| Field | Draft Value | Status & What to Verify After User Login |
| --- | --- | --- |
| `allowedHosts` | `chatgpt.com`, `auth.openai.com`, `*.openai.com` | **待核实**：确认邮箱密码登录跳转链路是否涉及其他认证域（如 `auth0.openai.com`，已被 `*.openai.com` 覆盖；第三方 Google/Apple 登录不在承诺范围）。 |
| `login.url` | `https://chatgpt.com/auth/login` | **待核实**：确认入口页是否直接可用或已改为 `https://chatgpt.com/` 自动跳转。 |
| `login.loggedInWhen.urlMatches` | `^https://chatgpt\.com/(?:\?.*|c/.*|g/.*)?$` | **待核实**：确认登录完成后落点 URL 是否命中且不会在未登录首页误触发。 |
| `steps[session].url` / `extract.accessToken` | `GET /api/auth/session` → `$.accessToken` (`sensitive`) | **待核实**：确认 WKWebView 同源 `fetch` 是否返回 `accessToken`，且未触发反爬挑战。 |
| `steps[account].url` | `GET /backend-api/accounts/check/v4-2023-04-27` | **待核实**：确认接口日期版本号 `v4-2023-04-27` 是否仍有效或已升级。 |
| `steps[account].extract.*` | `$.accounts.default.entitlement.{subscription_plan,has_active_subscription,expires_at,will_renew}` | **待核实**：确认个人/Team/Pro 账号是否总在 `accounts.default` 下，以及字段名和日期格式（ISO-8601）。 |
| `output.planName.map` / `noSubscriptionWhen` | `chatgptfreeplan`/`free`/`hasActive == false`；`chatgptplusplan` → `Plus` 等 | **待核实**：核对 Plus / Pro / Team / Go / Free 的真实枚举字符串。 |
| `output.priceMinor` / `currency` | `null` | **待核实**：`accounts/check` 公开信息中通常不含价格；确认是否有独立账单接口可读取价格，否则留空由用户确认页手动补充。 |

### 2. Claude (`rules/claude.json`)

| Field | Draft Value | Status & What to Verify After User Login |
| --- | --- | --- |
| `allowedHosts` | `claude.ai`, `*.claude.ai`, `accounts.anthropic.com` | **待核实**：确认邮箱验证码登录过程中经过的全部主框架域名。 |
| `login.url` / `loggedInWhen` | `https://claude.ai/login` → `^https://claude\.ai/(?:new|chats|recents|settings|\?.*)?$` | **待核实**：确认邮箱登录完成后的实际落点路径（`/new` 或 `/`）。 |
| `steps[orgs]` | `GET /api/organizations` → `$[0].{uuid,billing_type,rate_limit_tier}` | **待核实**：确认多组织账号中个人订阅所在下标、以及 `billing_type` / `rate_limit_tier` 字段名。 |
| `steps[subscription].url` | `GET /api/organizations/{{orgs.orgId}}/subscription_details` | **待核实**：确认该接口路径是否仍存在且返回 JSON；若返回 404/403，需改为 `navigate` 到 `https://claude.ai/settings/billing` + `domText`。 |
| `steps[subscription].extract.*` | `status`, `plan`, `current_period_end`, `cancel_at_period_end`, `amount`, `currency` | **待核实**：确认 `current_period_end` 是 ISO-8601 还是 Unix 时间戳（如为秒级需改为 `unixSeconds`）、`amount` 是美分还是美元（如为美元需改为 `minorUnits`）。 |
| `output.noSubscriptionWhen` / `planName.map` | `billingType` in `free/none` 或 `status` in `none/inactive/...`；`pro`/`max`/`team` 映射 | **待核实**：核对免费号、Pro、Max (5x/20x)、Team 的真实返回值。 |

### 3. RunningHub (`rules/runninghub.json`)

| Field | Draft Value | Status & What to Verify After User Login |
| --- | --- | --- |
| `allowedHosts` | `www.runninghub.cn`, `runninghub.cn`, `*.runninghub.cn`, `www.runninghub.ai`, `*.runninghub.ai` | **待核实**：确认用户账号归属 `.cn` 还是 `.ai` 站，以及登录跳转是否涉及其他域名。 |
| `login.url` / `loggedInWhen` | `https://www.runninghub.cn/login` → `home/workbench/user/member/vip` | **待核实**：确认是独立 `/login` 页面还是首页弹窗登录，以及手机号/邮箱登录成功后的 URL 变化。 |
| `steps[memberPage].url` & `waitFor.selector` | `navigate` `https://www.runninghub.cn/user/vip`；占位选择器 | **待核实**：核实会员中心真实路由；若存在干净的会员 JSON 接口，建议替换为 `fetchJson` 步骤以提高稳定性。 |
| `steps[planText/expireText/autoRenewText/priceText].selector` | `[data-testid='vip-*'], .vip-*`（占位选择器） | **待核实**：登录后检查真实 DOM 结构替换全部 CSS 选择器。 |
| `steps[expireText/priceText].regex` | 中文/数字日期与价格正则 | **待核实**：确认页面真实日期格式（如 `2027-01-15` vs `2027年1月15日`）与价格展示（区分周期会员与一次性 RH 币充值包）。 |
| `output.noSubscriptionWhen` / `autoRenew.map` | `免费版`/`普通用户`/`未开通`；`已开启自动续费` 等 | **待核实**：核对未开通会员时的页面文案和自动续费开关状态文案。 |
