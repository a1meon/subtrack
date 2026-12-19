# SubTrack 技术架构（第一阶段 & V2 演进规范）

- 版本：v0.2（2026-12-17，研发·架构师；基于 v0.1 第一阶段架构增补 V2 完整规范与接口冻结）
- 状态：第一阶段 & V2 第 16 节决定已确认，供 W1–W4 并行开发
- 依据：研发团队PM 事项「个人应用订阅管理工具：需求澄清与方案」「订阅管理 App 第一阶段：可用的 iOS 和 macOS 版」「SubTrack V2 架构与多源发布方案」

---

## 0. 约束与目标

| 类别 | 内容 |
|---|---|
| 端 | Flutter；iOS（17+）+ macOS（14+）；默认深色专业主题（`ThemeMode.dark`，V2 扩展 4 模式含定时切换）；后续 Android、Windows，不重写 |
| 云 | Supabase 免费版（Postgres + Auth + Realtime）；**只同步订阅记录与分类/额度元数据**；一周无访问项目会暂停 |
| 隐私 | 平台登录信息（Cookie、Token、密码）、L1 直连密钥（VPN 订阅链接、DeepSeek API Key）及自动填入凭据**只在本机**：OS 钥匙串（`ThisDeviceOnly`，零云同步、零明文降级）+ 按账号隔离的 WebView 数据存储。任何代码路径都不得把它们写入 Supabase、日志或崩溃报告 |
| 提醒 | 本地通知：默认到期前 3 天、前 1 天各一次（可加"当天"）；每台设备各自提醒；赠送/打包订阅照常提醒；FCM 第一阶段不接（见 §9） |
| 数据来源 | V2 三层通道：**L1** 本机密钥直连（VPN `Subscription-Userinfo` / DeepSeek API 余额） · **L2** App 内 `SessionWebView` 声明式规则（9 个内置平台 + 参数化 `tpl_v2board`） · **L3** 主流平台目录 `assets/platforms.json` + OTA `rules/index.json`（`schema: 2`）与手动录入兜底 · 邮箱账单解析（第二阶段） |
| 分发 | 双仓库三源更新（`cnb.cool → Gitee → GitHub`）：源码仓全私有（`cnb.cool` / `github.com` 为 `a1meon/subtrack`，`gitee.com` 为 `a1meon_admin/subtrack`），产物发布仓公开且零源码（`cnb.cool` / `github.com` 为 `a1meon/subtrack-releases`，`gitee.com` 为 `a1meon_admin/subtrack-releases`），Release 资产配合 Ed25519 + SHA-256 验签；macOS 挂载 `.dmg` 安装，iOS 只读沙盒合规跳转 TestFlight / App Store |
| 成本 | 只用免费服务；任何付费、注册外部账号、发布动作先报告研发团队PM |

非功能目标：离线可用（本地为准、联网再同步）；冷启动 < 1.5s；首页 200 条订阅滚动流畅；可观测（本地结构化日志，脱敏）；读取规则可在线更新且防篡改。

---

## 1. 总体架构

```
┌──────────────────────────── Flutter App ────────────────────────────┐
│  UI (features/*)  ──►  Riverpod Providers / Controllers             │
│                           │                                          │
│            ┌──────────────┼───────────────┬─────────────────┐        │
│            ▼              ▼               ▼                 ▼        │
│   SubscriptionRepo   AccountRepo   ReminderScheduler   ReaderService │
│            │              │               │                 │        │
│            ▼              ▼               ▼                 ▼        │
│      Local DB (drift/SQLite) ◄── SyncEngine ──► Supabase   RuleEngine│
│            ▲                                     (只含订阅记录)  │    │
│            │                                                 ▼    │
│   SecureStore (钥匙串: 邮箱凭据等)          SessionWebView 原生插件  │
│                                             (每账号独立数据存储)     │
└──────────────────────────────────────────────────────────────────────┘
          Supabase: auth · public tables + RLS · Realtime · Storage(读取规则)
```

原则：
1. **本地优先**：所有读写先落本地 SQLite，UI 只读本地；SyncEngine 负责与 Supabase 双向同步。
2. **敏感数据物理隔离**：登录态只存在 WebView 数据存储和钥匙串里，数据模型中没有任何存放凭据的字段，同步层用白名单字段序列化。
3. **平台差异收敛在适配层**：读取逻辑由 JSON 规则描述，新增平台不用发版。

---

## 2. 模块划分

| 模块 | 职责 | 归属 |
|---|---|---|
| `app` | 启动、依赖注入、路由（go_router）、主题（默认深色 + V2 4 模式含定时切换）、环境配置（`AppEnv`）、国际化 | 前端 |
| `features/home` | 首页列表：按到期排序、分类筛选、红黄绿预警、用量/余额进度、每月费用汇总 | 前端 |
| `features/subscriptions` | 订阅新增/编辑/删除，周期与到期日推算，打包/赠送与无固定到期标记 | 前端（领域逻辑在 `domain`，双方共用） |
| `features/accounts` | 平台、账号管理（同一平台多账号），进入登录 WebView 或 L1 直连配置 | 前端 |
| `features/reader` | 触发 L1/L2 读取、显示读取结果与失败原因、OAuth 引导条、确认后写入订阅 | 前端 |
| `features/settings` | 云同步登录、提醒设置、外观（4 模式）、已保存的登录/自动填入管理、多源应用与规则更新 | 前端 |
| `domain` | 纯 Dart 实体、值对象、到期日推算、预警等级、费用汇总（排除 `isBundled`）、用量四元组校验；无 Flutter 依赖，100% 单元测试 | 共用（架构师把关） |
| `data/local` | drift 数据库、DAO、迁移（含 V2 分类/打包/无到期/用量字段） | 后端 |
| `data/remote` | Supabase 客户端、DTO（白名单序列化）、远端仓储 | 后端 |
| `data/sync` | SyncEngine：变更队列、增量拉取、Realtime 订阅、冲突处理 | 后端 |
| `data/repositories` | 仓储与安全存储接口（含 `CredentialVault`、`DirectSecretVault`、`MultiSourceUpdater`） | 后端 |
| `reminders` | 本地通知调度（flutter_local_notifications + timezone） | 后端 |
| `reader` | L1 直连读取器（VPN `Subscription-Userinfo` / DeepSeek API）、L2 `RuleEngine`、规则下载与验签、适配器接口 | 后端 |
| `plugins/session_webview` | 原生插件（Swift，iOS/macOS 共用，Pigeon 强类型接口）：按账号隔离的 WKWebView、交互/弹窗修复与本机钥匙串自动填入 | 后端（原生） |
| `supabase/` | SQL 迁移（`0001`、`0002`）、只读校验脚本、RLS、RLS 测试、后续 Edge Functions | 后端 |
| `rules/` | 读取规则 JSON 源文件（`schema: 2`）、平台目录与签名脚本 | 后端 |

---

## 3. 数据模型

### 3.1 实体

```dart
// domain/entities.dart（示意，实际用 freezed；含 V2 字段）
class Platform {            // 平台目录：ChatGPT、Claude、RunningHub、Cursor、Netflix...
  String id;                // 稳定 slug，如 "chatgpt"；自建平台为 uuid v4
  String name;
  String monogram;          // 字母图标文字，如 "RH"（第一阶段只用字母图标，见 docs/design/03）
  String colorLight;        // 字母图标底色 #RRGGBB（浅/深色）
  String colorDark;
  String? iconUrl;          // 第一阶段留空，不联网抓图标
  String? iconEmoji;        // 用户自选 emoji（随自建平台同步）
  String? localIconPath;    // 用户自选图片，仅本机，不同步
  String? homepageUrl;
  PlatformCategory category;// 平台默认分类，见 §3.2。单条订阅可独立选择分类。
  ReadChannel? readChannel; // V2 自建平台可选通道枚举: sub_url | tpl_v2board | tpl_sspanel | api_key（仅存枚举，严禁存链接/密钥/密码）
  List<PlanPreset> planPresets; // V2 内置目录/OTA 套餐预设（仅来自目录，不入云端 custom_platforms）
  bool supportsWebReader;   // 是否有 L2 WebView 读取规则
  bool isCustom;            // 用户自建平台
}

class Account {             // 某用户在某平台的一个账号
  String id;                // uuid v4（客户端生成）
  String? userId;           // 未登录时为 null；首次登录 Supabase 时把本机所有 null 行回填为当前用户再上传
  String platformId;
  String label;             // 显示名，如 "工作号"
  String? note;             // 账号备注（可同步；禁止写密码）
  String sessionKey;        // 本机 WebView 数据存储 ID（uuid），**不同步**，仅存本地表
  DateTime? lastReadAt;     // 最近一次成功读取
  ReadStatus readStatus;    // never | ok | needsLogin | ruleError | unsupported
}

class Subscription {
  String id;                // uuid v4
  String? userId;           // 未登录时为 null；首次登录 Supabase 时把本机所有 null 行回填为当前用户再上传
  String accountId;
  String planName;          // 套餐，如 "Plus"
  int? priceMinor;          // 价格，最小货币单位（分/美分），避免浮点；null = 未知（读取拿不到价格时），不计入月费汇总
  String? currency;         // ISO 4217：CNY / USD ...；与 priceMinor 同时为空或同时有值。手动录入表单里两者必填
  BillingCycle cycle;       // unit + count
  LocalDate anchorDate;     // 计费锚点（首次扣费日），只有年月日
  LocalDate nextDueDate;    // 下次到期日
  bool autoRenew;
  SubscriptionStatus status;// active | cancelled | expired | paused
  DataSource source;        // V2: manual | webReader | subUrl | apiKey | email
  bool isBundled;           // V2: 是否为打包/赠送会员（如 88VIP 附赠）；true 时不计入月费汇总，但照常到期提醒
  String? bundledWith;      // V2: 归属权益包名称（最多 100 字，如 "88VIP" / "Apple One"）
  bool noExpiry;            // V2: 是否无固定到期日（如 VPN expire=0 不限时流量包、DeepSeek 预付余额）
  QuotaUnit? quotaUnit;     // V2: bytes | balanceMinor (DB: balance_minor) | credits；null 时 quotaUsed/quotaTotal 必为 null
  int? quotaUsed;           // V2: 已用额度（非负整数）
  int? quotaTotal;          // V2: 总额度/可用余额（非负整数；与 quotaUnit 配套）
  String? quotaCurrency;    // V2: ISO 4217 三位大写字母；当且仅当 quotaUnit == balanceMinor 时非空
  Set<String> manualFields; // 用户手动改过的字段（planName/priceMinor/nextDueDate...），读取结果不静默覆盖
  List<int>? reminderOffsets; // null = 用全局设置；否则本订阅单独设置，如 [3,1,0]（0 = 当天）
  String? note;             // 订阅备注
  DateTime localUpdatedAt;  // 本机最后修改时间（离线也有）
  DateTime? serverUpdatedAt;// 服务端 updated_at，未同步过为 null；同步游标和冲突判断只用它
  DateTime? deletedAt;      // 软删除
}

class BillingCycle { CycleUnit unit; int count; } // unit: day | week | month | year；季度 = month×3；自定义 = 每 N 天/月
```

仅本机、不同步的字段与存储：`Account.sessionKey`、`lastReadAt`、`readStatus`、`Platform.localIconPath`；设备级设置（提醒时间点、每天几点、免打扰开关、外观模式及定时切换时段）；以及本机钥匙串（`ThisDeviceOnly`）中的 L1 直连密钥（`DirectSecretVault`）与自动填入账号密码（`CredentialVault`）。

### 3.2 领域规则（`domain`，必须有单元测试）

- **到期日推算**：`nextDue(anchor, cycle, today)` = 从 anchor 起按周期累加，取第一个 ≥ today 的日期。按月/年累加时**以锚点日为准并做月末钳制**：锚点 1/31 → 2/28(29) → 3/31，而不是 3/28。
- **自动滚动**：`noExpiry=false` 时，`autoRenew=true` 且 `nextDueDate < today` 在打开 App 或后台刷新时自动推到下一周期，`autoRenew=false` 则标记 `expired`；**`noExpiry=true`（如 VPN `expire=0` 或按量余额）不参与到期自动滚动和过期判定**。
- **预警等级**（默认值，可在设置里调）：红 = 已过期或剩余 ≤ 3 天；黄 = 4–7 天；绿 = > 7 天。
- **每月费用汇总（`countsTowardsMonthlyTotal`）**：每条订阅折算到月：`price × 30.4375 / 周期天数`（年 = 价格/12，周 = 价格×52/12）。**按币种分别汇总**，不做汇率换算。计入条件：未软删除、`status == active`、价格非空、且 **`isBundled == false`**（打包/赠送会员不重复计入月费，但**保留到期提醒**）。
- **用量四元组不变量**：
  - `quotaUsed` 与 `quotaTotal` 均须 `>= 0`（可为空）；
  - 当 `quotaUnit == null` 时，`quotaUsed`、`quotaTotal`、`quotaCurrency` 必须全为 `null`；
  - `quotaCurrency != null` 当且仅当 `quotaUnit == balanceMinor`（且匹配 `^[A-Z]{3}$`）。
- **分类与搜索**　保留 `ai_tools`、`video`、`music`、`vpn`，增加 `design`（设计创作）、`development`（开发工具）、`cloud_storage`（云存储）、`productivity`（办公效率）、`membership`（购物与会员）、`security`（安全隐私）。`other` 兜底，「全部」只用于筛选。内置平台按 ID 采用应用目录的主分类，已验证的规则目录仍提供套餐等元数据。搜索别名不参与计数，自定义平台使用各自的 UUID。
- **本地兼容**　Drift schema 3 在事务中放宽 V2 的自定义平台分类约束。由 V1 升级且该列无限制的库无需重建。历史 `ai` 继续解析为 `ai_tools`，`storage` 和未知值保留原有 `other` 行为。
- **同步兼容**　单条订阅的手动分类以唯一的 `category:<wireValue>` 保存在 `manual_fields`。仅修改分类时只写该字段和同步标记，未指定分类时使用平台默认值。V2 服务端 `custom_platforms.category` 仅接受原四类及 `other`，因此新六类的平台默认值上传为 `other`，回拉时保留本机扩展分类。新设备上的自定义平台默认值可能显示「其他」。新建订阅（含首次自动读取）会把自定义平台的扩展分类记入订阅，支持新版客户端间同步。旧客户端保留该标记但不显示独立分类。
- **剩余天数**按本地日历日差计算，不按 24 小时。
- **灰色（muted，只管显示颜色）**：已暂停，或已关闭自动续费且过期超过 30 天。是否发提醒另见 §8：只有已暂停的订阅默认不提醒。
- **续费一期**（左滑/通知按钮）：`nextDueDate` 按周期推一期，并把 `nextDueDate` 记入 `manualFields`。
- **账号名称（`label`）**在同一平台内不可重复（本地校验 + 远端活跃行部分唯一索引 `accounts_label_unique`，软删除后可复用；可选备注字段为 `note`）。
- 日期一律存"日期"（无时区），通知按设备当前时区、用户设定的时间（默认 09:00）触发。

### 3.3 读取规则 JSON 格式（v1）

规则描述"打开哪个页面、怎样判定已登录、调用哪个接口、从结果里取哪些字段"。规则**只允许声明式步骤**，不允许下发任意 JS，防止规则被篡改后窃取登录态。

```json
{
  "schema": 1,
  "platformId": "chatgpt",
  "version": 3,
  "minAppVersion": "0.1.0",
  "allowedHosts": ["chatgpt.com", "auth.openai.com"],
  "login": {
    "url": "https://chatgpt.com/auth/login",
    "loggedInWhen": { "urlMatches": "^https://chatgpt\\.com/(\\?.*)?$" }
  },
  "steps": [
    {
      "id": "session",
      "type": "fetchJson",
      "url": "https://chatgpt.com/api/auth/session",
      "method": "GET",
      "withCredentials": true,
      "extract": { "accessToken": "$.accessToken" },
      "sensitive": ["accessToken"]
    },
    {
      "id": "account",
      "type": "fetchJson",
      "url": "https://chatgpt.com/backend-api/accounts/check/v4-2023-04-27",
      "headers": { "Authorization": "Bearer {{session.accessToken}}" },
      "extract": {
        "plan": "$.accounts.default.entitlement.subscription_plan",
        "expiresAt": "$.accounts.default.entitlement.expires_at",
        "autoRenew": "$.accounts.default.entitlement.will_renew"
      }
    }
  ],
  "output": {
    "planName":   { "from": "account.plan", "map": { "chatgptplusplan": "Plus", "chatgptpro": "Pro" } },
    "nextDueDate":{ "from": "account.expiresAt", "parse": "iso8601" },
    "autoRenew":  { "from": "account.autoRenew", "parse": "bool" },
    "priceMinor": { "const": null },
    "currency":   { "const": null }
  },
  "signature": "base64-ed25519..."
}
```

> 上例中的接口路径和字段**只是格式示意，未经验证**。三个平台的真实接口由后端在接通时抓取确认，可能需要改用 `domText`（读页面文字）步骤。

步骤类型（v1）。**以 `plugins/session_webview/lib/src/session_webview_client.dart` 和 `StepRunner.swift` 文件头的说明为准**（字段、结果格式、错误码），下表只是概要：

| type | 说明 |
|---|---|
| `fetchJson` | 在该账号 WebView 的页面上下文里 `fetch(url, {credentials:'include'})`，返回 JSON |
| `navigate` | 打开 URL，等 `waitFor`（选择器或 URL 正则）出现 |
| `domText` | 用 CSS 选择器读文本，可带 `regex` 取分组 |
| `extract` | JSONPath（`$.a.b[0]`）或上一步结果的字段引用 |

安全约束与 V2 通道扩展：
- 所有 URL 的 host 必须在 `allowedHosts` 内，引擎强制校验，包括重定向。
- `sensitive` 标记的值只在内存中传递，不落库、不写日志、不进入 `output`。
- 规则包由维护者用 Ed25519 私钥签名，App 内置公钥验签；验签失败的规则直接丢弃并回退到本地内置版本。私钥不进仓库。
- V2 规则包与内置平台目录通过 `MultiSourceUpdater`（见 §11.2）从三源 Release 资产拉取（`cnb.cool` / `github.com` 为 `a1meon/subtrack-releases`，`gitee.com` 为 `a1meon_admin/subtrack-releases`；资产含 `rules-latest.json` / `rules/index.json`，`schema: 2`），App 内置一份 `assets/platforms.json` 作为离线基线，并携带 `planPresets` 与 `readChannel` 声明，新增平台与套餐预设不用发版。

规则包字段名与 Dart 实体不同（`displayName`→`name`、`supportsInAppRead`→`supportsWebReader`、`color.light/dark`→`colorLight/colorDark`），由 `PlatformCatalogEntry` DTO 转换。自建平台没有品牌色，按名称哈希取色，本地推算不同步。

```json
{
  "schema": 2,
  "platformId": "runninghub",
  "displayName": "RunningHub",
  "monogram": "RH",
  "color": { "light": "#2563EB", "dark": "#3B6FE0" },
  "category": "ai_tools",
  "homepageUrl": "https://www.runninghub.cn",
  "supportsInAppRead": true,
  "readChannel": null,
  "ruleVersion": 2,
  "planPresets": [
    { "planName": "基础会员", "priceMinor": 3990, "currency": "CNY", "cycleUnit": "month", "cycleCount": 1 }
  ]
}
```

#### 三层读取通道（V2：L1 / L2 / L3）

| 通道 | 适用对象 | 实现方式与数据映射 | 安全边界 |
|---|---|---|---|
| **L1 直连密钥通道**（`DirectSecretVault`） | 通用 VPN 机场（`sub_url`）、DeepSeek API（`api_key`） | ① **VPN `Subscription-Userinfo` 响应头读取器**：优先发 `HEAD`，若服务端不支持则发 `GET` 并在读到响应头或 4KB 后立刻中止（不拉取完整节点列表）；解析 `upload`、`download`、`total`、`expire`；`expire=0` 时置 `noExpiry=true`；写入 `source=subUrl`、`quotaUnit=bytes`、`quotaUsed=upload+download`、`quotaTotal=total`。<br>② **DeepSeek API 余额读取器**：`GET https://api.deepseek.com/user/balance`（Bearer Token 来自本机钥匙串），写入 `source=apiKey`、`quotaUnit=balanceMinor`、`quotaCurrency`、`quotaTotal`、`noExpiry=true`。 | 订阅链接与 API Key 仅存本机 OS 钥匙串（`ThisDeviceOnly`，零明文降级），**绝不同步云端**；`custom_platforms.read_channel` 只同步通道枚举类型。 |
| **L2 声明式规则 + `SessionWebView`**（`RuleReaderService`） | 9 个内置平台 + 参数化模板 `tpl_v2board` | ① **9 个内置平台**：`chatgpt`、`claude`、`runninghub`、`cursor`、`midjourney`、`perplexity`、`netflix`、`bilibili`、`spotify`。<br>② **参数化 `tpl_v2board` 模板**：统一调用 `/api/v1/user/getSubscribe`，运行时**仅将用户配置的精确 `https://host` 注入 `allowedHosts`**（强制 HTTPS，禁止通配符）。（`tpl_sspanel` 预留在 schema 枚举中供后续扩展。） | 声明式步骤 + 严格 `allowedHosts` + Ed25519 验签 + 每账号独立 `WKWebsiteDataStore`。 |
| **L3 目录预设 + 手动兜底** | 全量主流订阅目录（AI 工具 / 影音 / 音乐 / VPN / 其他） | `assets/platforms.json` + OTA `rules/index.json`（`schema: 2`）提供全量主流平台及 `planPresets`（套餐/周期/常见价位），配合 `isBundled`/`bundledWith`、`noExpiry`、用量四元组完成一键录入与追踪。 | 目录与规则索引均经 Ed25519 验签；不产生任何网络登录态。 |

- **出站 HTTPS 与 SSRF 防护（`SsrfUrlGuard` / `SafeHttpDownloader`）**：L1 订阅链接、`tpl_v2board` 面板地址及三源更新下载器统一强制 `https://`，拒绝内嵌 `userInfo`、通配符、IPv6 zone-id、非标准 IPv4 记法与本机/私网字面量主机，并在直连模式下对每跳重定向的本机 DNS 解析结果拦截回环、RFC 1918、链路本地/云元数据、CGNAT 与 IPv6 ULA 地址；启用系统代理且目标主机走代理时跳过本机 DNS 校验，但仍执行字面量主机校验。**已知限制**：TUN 模式下为兼容代理客户端的 IPv4 Fake-IP DNS 应答，`198.18.0.0/15` 刻意放行；而 `fc00::/7` 段的 IPv6 Fake-IP 因与 IPv6 ULA 私网段重叠仍会被拦截，此时有效订阅链接也会被拒；不能放宽成“有一个公网地址就放行”，因为实际连接可能用到其中任何一个地址。检查解析结果后 `HttpClient` 连接时会再次解析，连接没有固定到已检查的地址；因每一跳都是 HTTPS 并按主机名校验证书而接受。系统代理不可达时会按 `PROXY …; DIRECT` 改为直连，且不做解析检查。

---

## 4. Supabase 表结构与 RLS

本地与远端字段一致，但**远端没有 `session_key`、没有任何凭据字段**；服务端 `updated_at` 映射到本地 Drift 的 `server_updated_at`（`local_updated_at`、`dirty`、`synced_at` 仅留本机）。

完整可直接在 **Supabase Dashboard → SQL Editor** 执行的迁移与只读校验脚本见：
- V1 初始化迁移：[`supabase/migrations/0001_initial_sync_schema.sql`](../supabase/migrations/0001_initial_sync_schema.sql)（只读校验：[`0001_verify_schema_rls.sql`](../supabase/migrations/0001_verify_schema_rls.sql)）
- V2 增量迁移（分类、读取通道枚举、打包会员、无固定到期、用量四元组）：[`supabase/migrations/0002_v2_categories_quota_and_bundles.sql`](../supabase/migrations/0002_v2_categories_quota_and_bundles.sql)（只读校验：[`0002_verify_v2_schema.sql`](../supabase/migrations/0002_verify_v2_schema.sql)）
- 客户端配置（`--dart-define-from-file=config/supabase.local.json` 与 `SUPABASE_PUBLISHABLE_KEY`）及手工执行步骤见：[`docs/supabase-setup.md`](supabase-setup.md)

核心设计摘要：
- 4 张 `public` 表：`custom_platforms`、`accounts`、`subscriptions`（三张同步表，均含 `created_at`/`updated_at`/`deleted_at`）、`devices`（第二阶段 FCM 预留，第一阶段不使用）。
- V2 增量列与完整性约束（`0002`）：
  - `custom_platforms`：新增 `category text not null default 'other'`（CHECK `ai_tools | video | music | vpn | other`）与 `read_channel text`（CHECK `null` 或 `sub_url | tpl_v2board | tpl_sspanel | api_key`，**仅存通道类型枚举，绝不存任何订阅链接、API Key 或密码**）。
  - `subscriptions`：扩展 `subscriptions_source_chk` 为 `('manual', 'webReader', 'subUrl', 'apiKey', 'email')`；新增 `is_bundled boolean not null default false`、`bundled_with text`（≤ 100 字）、`no_expiry boolean not null default false`、以及整数用量四元组 `quota_unit`（`bytes | balance_minor | credits`）、`quota_used`（`bigint >= 0`）、`quota_total`（`bigint >= 0`）、`quota_currency`（`^[A-Z]{3}$`）。
  - 空值安全跨列不变量（使用 `coalesce` 规避 SQL 三值 NULL 陷阱）：
    - `subscriptions_quota_currency_pair_chk`：`check ((coalesce(quota_unit, '') = 'balance_minor') = (quota_currency is not null))`
    - `subscriptions_quota_values_require_unit_chk`：`check (quota_unit is not null or (quota_used is null and quota_total is null))`
- V1 基线完整性约束（`0001` 延续）：
  - `accounts`：`(id, user_id)` 唯一键 + 活跃行部分唯一索引 `accounts_label_unique (user_id, platform_id, label) where deleted_at is null`；`label` 非空且 1–60 字。
  - `subscriptions`：价格与币种配对约束 `(price_minor is null) = (currency is null)`、`currency ~ '^[A-Z]{3}$'`、`reminder_offsets`（Scheme A 单订阅覆写，允许 `null` 或 `0..365` 数组）、以及同用户复合外键 `(account_id, user_id) references public.accounts (id, user_id) on delete cascade`。
- 服务端权威时间戳与不可变审计列：`BEFORE INSERT OR UPDATE` 触发器函数 `public.enforce_sync_audit_columns()`（`SET search_path = ''`）强制用服务端 `pg_catalog.now()` 写入 `updated_at`，并锁定 `id`/`user_id`/`created_at` 在 `UPDATE` 时不可篡改。
- 增量同步索引：4 张表均建 `(user_id, updated_at)` 索引，`subscriptions` 另建 `(account_id)` 索引。
- 权限与 RLS：`0001` 与 `0002` 均重申最小权限基线——撤销 `public`、`anon` 与 `authenticated` 的全部默认表权限，3 张软删除同步表仅向 `authenticated` 授予 `SELECT/INSERT/UPDATE`（**严禁硬 `DELETE`/`TRUNCATE`**，避免离线设备漏掉墓碑），`devices` 另授 `DELETE`；所有表启用 RLS 并按命令拆分 `authenticated` 策略，统一使用 `(select auth.uid()) = user_id`（`subscriptions` 的 `INSERT`/`UPDATE` 同时校验目标 `account_id` 属于当前用户）。
- Realtime：`custom_platforms`、`accounts`、`subscriptions` 幂等加入 `supabase_realtime` 发布（`devices` 不加入）。

认证：Supabase Auth **邮箱 + 一次性验证码（OTP）**，不用魔法链接（桌面端深链麻烦），不用第三方 OAuth（需要额外注册）。匿名不可同步，未登录时 App 完全本地可用。

RLS 验收：执行 `0001` 后在 SQL Editor 运行 `0001_verify_schema_rls.sql` 确认 14 项静态检查全部 `PASS`；执行 `0002` 后运行 `0002_verify_v2_schema.sql` 确认全部 V2 增量列、10 项约束、零敏感列及 `0001` 基线均返回 `PASS`；后端另需提供双用户隔离验证（两个测试用户互相读写对方行必须失败）。

---

## 5. 同步（SyncEngine）

- 本地每张同步表多两个列：`dirty`（本地有未推送修改）、`synced_at`。
- **推**：本地写入即 `dirty=1`；联网时按表批量 `upsert`（`on conflict(id)`），成功后清 `dirty` 并用返回的 `updated_at` 回写。
- **拉**：记住每表最后一次拉到的 `max(updated_at)`，增量 `select ... where updated_at > cursor`；同时订阅 Realtime 变更做即时更新。
- **冲突**：行级最后写入者胜（以服务端 `updated_at` 为准）。本地 dirty 行在拉取时遇到更新的远端版本：远端胜，丢弃本地修改并记一条日志（个人工具、单人多设备，冲突概率低，第一阶段可接受）。
- **删除**：软删除（`deleted_at`），30 天后本地物理清理。
- **白名单序列化**：DTO 用显式 `toRemoteJson()`，字段写死；有单元测试断言输出里不出现 `session_key` 等本地字段。
- 触发时机：App 启动、回到前台、本地写入后 2s 防抖、Realtime 事件、手动下拉刷新。
- Supabase 项目暂停（一周无访问）时：同步失败不影响本地使用，设置页显示"云端不可用"。

---

## 6. 平台读取适配器接口

```dart
// reader/reader_adapter.dart
abstract interface class ReaderAdapter {
  String get platformId;
  /// 登录页所需参数（来自规则）；登录页 UI 由前端渲染，见 §13 ReaderService.prepareLogin
  LoginSpec loginSpec(Account account);
  /// 无界面（或隐藏 WebView）执行读取；不修改数据库，只返回结果
  Future<ReadResult> read(Account account);
  /// 清除该账号的本机登录态
  Future<void> logout(Account account);
}

sealed class ReadResult {}
class ReadOk extends ReadResult { final SubscriptionSnapshot snapshot; }   // planName/nextDueDate/autoRenew/price?/currency?
class ReadNeedsLogin extends ReadResult {}
class ReadRuleError extends ReadResult { final String stepId; final String message; } // message 已脱敏
class ReadUnsupported extends ReadResult {}
class ReadNoSubscription extends ReadResult {}  // 已登录，但该账号目前没有付费订阅（规则 output.noSubscriptionWhen 判定）
```

规则 `output` 增加可选 `noSubscriptionWhen`（如 `{ "from": "account.plan", "in": ["free"] }`），命中时返回 `ReadNoSubscription`，不靠"字段都为空"推断。

- 默认实现 `RuleBasedReaderAdapter(rule, sessionWebView)`：解释 §3.3 规则。特殊平台可写 Dart 子类覆盖。
- `ReaderService.refresh(accountId)` 调用适配器，得到 `SubscriptionSnapshot` 后：首次读取弹确认页让用户核对；之后按字段合并：不在 `manualFields` 里的字段直接用读取值；在 `manualFields` 里且与读取值不同的字段**不静默覆盖**，返回 `FieldConflict` 列表，由界面让用户选"用读取的 / 保留我的"（选前者则从 `manualFields` 移除）。读取值为空的字段保留原值。
- 每日自动刷新：iOS 用 `BGAppRefreshTask`（系统决定时机，不保证每天），macOS 在 App 运行时用定时器；另外每次打开 App 刷新超过 24 小时未读的账号。邮箱解析器以后实现同一个 `ReaderAdapter` 风格的 `EmailBillParser` 接口，产出同样的 `SubscriptionSnapshot`。

---

## 7. 多账号 WebView 会话隔离、交互修复与本机钥匙串自动填入（V2）

### 7.1 按账号隔离的 `WKWebsiteDataStore`

**方案：自写原生插件 `session_webview`（Swift，iOS/macOS 共用 darwin 实现，Pigeon 强类型接口）**，用 `WKWebsiteDataStore(forIdentifier: UUID)` 给每个账号一个持久、互相隔离的数据存储（Cookie、LocalStorage、IndexedDB 全隔离）。`Account.sessionKey` 就是这个 UUID，只存本地库。

- 要求 iOS 17+ / macOS 14+（本机 Xcode 满足；最低版本设为 iOS 17、macOS 14）。
- 插件 API（Pigeon `@HostApi` / `@FlutterApi` + PlatformView，完整冻结签名见 §13）：
  - `SessionWebView(sessionKey, initialUrl, allowedHosts)` 可见登录页组件，拦截不在白名单内的导航。
  - `runSteps(sessionKey, stepsJson, allowedHosts)` 用离屏 `WKWebView` 执行声明式规则步骤，返回 JSON。
  - `clear(sessionKey)` 调 `WKWebsiteDataStore.remove(forIdentifier:)`。
  - `fillCredential(viewId, expectedOrigin, username, password)` 在同源与可见输入框校验通过后自动填入账号密码。
- 为什么不用现成的 `flutter_inappwebview` / `webview_flutter`：它们目前不暴露按 identifier 创建数据存储，只能共享默认存储；靠"切换前导出/导入 Cookie"做隔离不可靠（HttpOnly、IndexedDB 丢失，并发读取会串号）。
- 删除账号时必须调用 `clear`；单元/集成测试验证 A、B 两个账号登录同一平台后读取结果不同。
- 后续平台：Android 用 androidx.webkit `Profile`（多 Profile API），Windows 用 WebView2 每账号独立 `userDataFolder`；插件接口保持不变。
- 钥匙串（`flutter_secure_storage` / 原生 Security framework，`ThisDeviceOnly`）存放：Supabase 会话、V2 L1 直连密钥（`DirectSecretVault`）、V2 WebView 自动填入凭据（`CredentialVault`），以及第二阶段邮箱凭据。**macOS 未签名运行时**钥匙串访问需要 `keychain-access-groups` 权限，开发期用 Xcode "Sign to Run Locally"（本地临时签名，不需要开发者账号）。

### 7.2 `SessionWebView` 交互修复与合规边界（V2）

- **手势与焦点修复**：
  - Flutter 嵌入层为 PlatformView 绑定 `EagerGestureRecognizer`，防止外层滚动容器吞掉点击、拖选与页面滚动。
  - macOS 原生侧在点击/挂载时主动请求 `window.makeFirstResponder(webView)`，并确保 PlatformView 容器不发生意外裁剪（unclipped platform view），保证输入框焦点、中文输入法（IME）与页面下拉浮层正常响应。
- **弹窗、新窗口与 JS 对话框**：
  - 开启 `javaScriptCanOpenWindowsAutomatically = true`，在 `WKUIDelegate.webView(_:createWebViewWith:for:windowFeatures:)` 中创建共享同一 `WKWebsiteDataStore` 的子弹窗 `WKWebView`（关闭时平滑回收并回到主视图），同时正确处理 `navigationAction.targetFrame == nil` 的新开标签页跳转。
  - 实现 `WKUIDelegate` 的 `alert` / `confirm` / `prompt` 原生弹窗回调，避免页面登录校验脚本阻塞。
- **被拦截第三方 OAuth 即时引导**：
  - 当页面导航命中内嵌 WebView 不被允许的第三方 OAuth 提供商（例如 Google OAuth `403 disallowed_useragent`）时，原生侧立即回调 `onBlockedThirdPartyAuth(viewId, providerHost)`，前端在 WebView 顶部展示即时引导条，指引用户改用邮箱密码/一次性验证码登录或手动录入。
- **严格合规边界（红线）**：
  - **严禁**任何形式自动识别、点击、等待绕过或破解 CAPTCHA / Cloudflare Turnstile / 人机校验。
  - **严禁**伪造 `User-Agent`、冒充系统浏览器身份或拦截修改请求头去绕过 Google OAuth `403 disallowed_useragent` 等访问控制策略。

### 7.3 本机钥匙串自动填入（用户确认的自动填入模式）

- **存储隔离**：所有自动填入凭据由 `CredentialVault` 严格保存在本机 OS 钥匙串（`kSecAttrAccessibleWhenUnlockedThisDeviceOnly` / `ThisDeviceOnly`），**零云端同步**、**零明文降级存储**（钥匙串不可用时直接降级禁用自动填入，绝不回退写 SQLite/文件）。
- **自动填入流程**：
  1. 原生 `WKUserScript`（`forMainFrameOnly: true`）检测到登录表单后通过 `onLoginFormDetected(viewId, origin, hasPasswordField)` 上报主帧规范源 `https://host[:port]`。
  2. Dart 侧按精确 `origin` + 当前 `accountId` 向 `CredentialVault.readForAutoFill` 查询已保存凭据；命中后调用 `fillCredential(viewId, expectedOrigin, username, password)`。
  3. 原生 Swift 执行双重门禁校验：
     - **精确同源校验**：实时核验 `webView.url` / `mainFrame.securityOrigin`（`https://host[:port]`）与 `expectedOrigin` 完全一致，拒绝非 HTTPS、子帧或跨域注入；
     - **可见输入框几何校验**：确认目标密码/账号输入框在页面中真实可见且已布局（`width >= 24 && height >= 16`，且非 `display:none`、`visibility:hidden` 或 `opacity <= 0.05`）。
  4. 校验通过后，通过 `HTMLInputElement.prototype.value` setter 写入值并派发 `input` 与 `change` 事件（兼容 React/Vue 等受控表单），随后在 WebView 顶部弹出毛玻璃提示条 `"已自动填入 <账号>"`；当同一精确 `origin` 存在多条凭据时，提示条附带账号切换按钮（按 `readById(credentialId, expectedOrigin: origin)` 切换）。
- **凭据捕获与内存清理**：
  - 表单提交时由 `forMainFrameOnly: true` `WKUserScript` 结合原生侧 `frameInfo.securityOrigin` 捕获候选凭据并触发 `onCredentialSubmitted(viewId, origin, username, password)`，通过原生风格毛玻璃确认条询问用户"保存 / 更新登录凭据"；**未点击确认绝不落钥匙串**。
  - WebView `dispose`、页面关闭或用户取消时，立即擦除内存中的凭据草稿。

---

## 8. 通知调度（ReminderScheduler）

- 插件：`flutter_local_notifications` + `timezone`，`zonedSchedule`，`AndroidScheduleMode.inexactAllowWhileIdle`（以后 Android 用）。
- 提醒设置是**设备级**（存本机，不同步）：时间点（提前 3 天 ✓、提前 1 天 ✓、当天 ✗）、每天几点（默认 09:00，设备本地时区）、"已暂停的订阅不提醒"开关（默认开；关闭了自动续费的订阅照常提醒）。订阅的 `reminderOffsets` 不为空时覆盖时间点。
- 每条活动订阅按时间点生成提醒项 `(subscription, offsetDays, fireAt)`，时间已过的丢弃。
- **同一时刻多条合并**：同一 `fireAt` 的提醒项合并成一条通知（"今天有 3 个订阅即将到期，共 $60.00"，金额按币种）。通知 ID = `hash(fireAt, 排序后的 subscriptionId 列表)` 取 31 位正整数；每次重排先全部取消再排，所以不需要逐条可取消。
- 通知操作（iOS/macOS notification category）：「已续费」→ 续费一期；「稍后提醒」→ 明天同一时间再排一条单次通知。点击通知 → 深链到该订阅的平台详情（合并通知 → 首页）。
- "即将到来的提醒"页直接展示 ReminderPlanner 对未来 14 天的计算结果；"发送测试通知"= 5 秒后的单次通知。
- **iOS 最多 64 条待发本地通知**：调度器只排最近的 60 条，其余在 App 启动、回到前台、后台刷新、任何订阅变更时整体重排（全部取消 → 重算 → 排前 60）。
- 同步拉到别的设备修改的订阅后也触发重排，所以**每台设备各自本地提醒，所有设备都会弹**。没有推送就无法做"只在一台设备弹出"的去重，第一阶段不做。
- 首次添加订阅时请求通知权限；被拒时首页顶部提示。
- 测试：调度器的"算出哪些通知"是纯函数（输入订阅列表和当前时间，输出通知计划），单元测试覆盖；真机/模拟器验收时用"发送测试通知"和调试菜单"把提醒时间改为 1 分钟后"。

---

## 9. FCM 与阻塞项

- FCM 在 iOS/macOS 上要通过 APNs 下发，**APNs 证书/密钥必须有付费 Apple 开发者账号**；另外要建 Firebase 项目（免费，但属于注册外部账号）。
- 第一阶段 6 条验收标准不依赖推送（提醒靠本地通知，跨设备靠 Supabase 同步后各自排本地通知），因此 **FCM 第一阶段只预留 `devices` 表和 `PushService` 接口，不接入**。等用户注册开发者账号后再做。

---

## 10. 目录结构

```
subtrack/
├── lib/
│   ├── main.dart
│   ├── app/                 # app.dart, router.dart, theme/ (light/dark, 设计令牌), di.dart
│   ├── domain/              # entities/, value_objects/, services/ (due_date.dart, alert_level.dart, cost_summary.dart)
│   ├── data/
│   │   ├── local/           # drift 数据库、表、DAO、迁移
│   │   ├── remote/          # supabase_client.dart, dto/, remote_repos
│   │   ├── sync/            # sync_engine.dart, change_queue.dart
│   │   └── repositories/    # SubscriptionRepository 等（UI 只依赖这些接口）
│   ├── reminders/           # reminder_planner.dart（纯函数）, reminder_scheduler.dart
│   ├── reader/              # reader_adapter.dart, rule_engine/, rule_store.dart, rule_verifier.dart
│   ├── features/
│   │   ├── home/ subscriptions/ accounts/ reader/ settings/   # 每个含 view/ 与 controller
│   └── shared/              # 通用组件、格式化、日志
├── plugins/session_webview/ # 原生插件（darwin/ Swift）
├── rules/                   # 读取规则源 JSON + tool/sign_rules.dart
├── config/                  # supabase.example.json（本地 supabase.local.json 不进仓库）
├── supabase/migrations/     # 0001_initial_sync_schema.sql、0001_verify_schema_rls.sql；tests/ RLS 测试
├── test/                    # 与 lib 同构的单元测试、widget 测试
├── integration_test/
├── ios/ macos/              # flutter create 生成
└── docs/                    # architecture.md, adr/
```

---

## 11. 技术选型

| 关注点 | 选择 | 理由 |
|---|---|---|
| 状态管理 | Riverpod 3（flutter_riverpod 3.x + riverpod_generator 4.x） | 可测、无 BuildContext 依赖 |
| 路由 | go_router | 官方维护，深链友好 |
| 本地库 | drift（SQLite） | 类型安全、迁移、流式查询，各端都支持 |
| 模型 | freezed + json_serializable | 不可变、copyWith、联合类型 |
| 云 | supabase_flutter | 官方 SDK，含 Auth/Realtime |
| 通知 | flutter_local_notifications + timezone | 成熟，四端支持 |
| 安全存储 | flutter_secure_storage | 钥匙串 / Keystore / DPAPI |
| WebView | 自研 session_webview 插件 | 见 §7 |
| 日志 | logger 包 + 自定义脱敏过滤 | 本地文件，不上传 |

依赖版本在骨架 `pubspec.yaml` 中锁定，升级走评审。

### 11.2 双仓库三源更新与分发架构（`MultiSourceUpdater` — V2）

为兼顾国内直连稳定性与零源码泄露，SubTrack 采用**双仓库隔离 + 三源 Release 资产回退**架构，`cnb.cool` 与 `github.com` 使用根命名空间 **`a1meon`**，`gitee.com` 使用 **`a1meon_admin`**：

- **私有源码仓（Private）**：`cnb.cool` / `github.com` 为 `a1meon/subtrack`，`gitee.com` 为 `a1meon_admin/subtrack`——仅存源代码，永不公开。
- **公开产物仓（Public，零源码）**：`cnb.cool` / `github.com` 为 `a1meon/subtrack-releases`，`gitee.com` 为 `a1meon_admin/subtrack-releases`——仅承载带 Ed25519 签名的 `latest.json`、`rules-latest.json`（及 `rules/index.json`、`rules/*.json`）与 Release 安装包产物。

#### 三源 Release 资产下载链路（规避 Gitee `/raw/main/` 403 防盗链）

由于 Gitee 对 `/raw/main/` 原始文件直链存在 `403` 防盗链拦截，三源统一改为拉取 **Release 附件资产**；客户端 HTTP 层**必须允许 HTTPS `302`/`307` CDN 重定向**，并完全依赖 **Ed25519 签名（`APP_UPDATE_PUBLIC_KEY` / `RULE_PUBLIC_KEY`）+ SHA-256 摘要 + 版本号单调递增校验** 保证产物真实性与防降级：

| 优先级 | 平台 | 清单与规则资产拉取方式 |
|---|---|---|
| **P1（首选）** | CNB（`cnb.cool`） | 直接请求：`https://cnb.cool/a1meon/subtrack-releases/-/releases/download/latest/latest.json`（以及同路径 `rules-latest.json`） |
| **P2（国内备源）** | Gitee | 先 `GET https://gitee.com/api/v5/repos/a1meon_admin/subtrack-releases/releases/latest` 读取 `tag_name`，再请求 `https://gitee.com/a1meon_admin/subtrack-releases/releases/download/<tag_name>/latest.json`（以及同路径 `rules-latest.json`） |
| **P3（国际兜底）** | GitHub | 直接请求：`https://github.com/a1meon/subtrack-releases/releases/latest/download/latest.json`（以及同路径 `rules-latest.json`） |

#### `AppEnv` 编译期可配常量与 `--dart-define` 覆盖

```dart
// lib/app/env.dart（V2 扩展）
abstract final class AppEnv {
  static const String updateSourceCnb = String.fromEnvironment(
    'UPDATE_SOURCE_CNB',
    defaultValue:
        'https://cnb.cool/a1meon/subtrack-releases/-/releases/download/latest/',
  );
  static const String updateSourceGitee = String.fromEnvironment(
    'UPDATE_SOURCE_GITEE',
    defaultValue:
        'https://gitee.com/a1meon_admin/subtrack-releases/releases/download/',
  );
  static const String updateSourceGiteeApiLatest = String.fromEnvironment(
    'UPDATE_SOURCE_GITEE_API_LATEST',
    defaultValue:
        'https://gitee.com/api/v5/repos/a1meon_admin/subtrack-releases/releases/latest',
  );
  static const String updateSourceGithub = String.fromEnvironment(
    'UPDATE_SOURCE_GITHUB',
    defaultValue:
        'https://github.com/a1meon/subtrack-releases/releases/latest/download/',
  );
  static const String appUpdatePublicKey = String.fromEnvironment(
    'APP_UPDATE_PUBLIC_KEY',
  );
}
```

任一源配置为空字符串时自动跳过该源；前序源超时、非 2xx 或验签失败时自动平滑回退到下一源。

#### 平台更新安装与沙盒合规

- **macOS**：三源回退下载安装包 → Ed25519 验签 `latest.json` + SHA-256 校验 `.dmg`（正式签名构建额外校验 `codesign`）→ 调用 `NSWorkspace.shared.open` 挂载 `.dmg` → 展示"一键退出当前应用以便拖入覆盖安装"按钮（兼容 App Sandbox，不尝试自覆盖可执行文件）。
- **iOS**：严格遵循 iOS 只读沙盒与 App Store 审核规范（不下载、不执行自更新二进制）→ 校验 Ed25519 签名的 `latest.json` 获取版本提示 → 仅允许白名单主机 `testflight.apple.com` 与 `apps.apple.com` 的外部跳转链接。

---

## 12. 编码规范

- `flutter_lints` + `very_good_analysis` 子集；CI（以后）要求 `dart analyze` 零警告、`dart format` 无差异。
- 分层依赖方向：`features → data/repositories(接口) → domain`；`domain` 不依赖任何 Flutter/第三方 IO 包；`features` 不直接调用 Supabase 或 drift。
- 金额用 `int` 最小货币单位；日期用自定义 `LocalDate`（只有年月日），禁止用 `DateTime` 存到期日。
- 时间相关逻辑注入 `Clock`，测试中可固定"今天"。
- 文件名 snake_case；一个文件一个公开类型；Widget 超过 200 行拆分。
- 所有颜色、间距、字体从主题设计令牌取（由 UX/UI 设计师的规范生成），禁止硬编码颜色；每个页面都要在深色模式下检查。
- 日志、异常信息、崩溃报告不得包含：Cookie、Token、密码、邮箱正文；`sensitive` 值类型 `Secret<String>` 的 `toString()` 返回 `***`。
- 提交：Conventional Commits（`feat:`、`fix:`、`chore:`…），一个提交只做一件事。
- 测试：`domain`、`reminders/reminder_planner`、`reader/rule_engine`、同步序列化必须有单元测试；核心页面 widget 测试。

---

## 13. 前后端接口约定

UI（前端）只依赖下列 Dart 接口和 Riverpod Provider；后端实现它们。双方先按接口并行开发，前端可用 `InMemory*` 假实现。

```dart
abstract interface class PlatformRepository {
  Stream<List<Platform>> watchAll();                       // 内置目录 + 自建
  Future<Platform> addCustom({required String name, String? homepageUrl});
}

abstract interface class AccountRepository {
  Stream<List<Account>> watchByPlatform(String platformId);
  Future<Account> create({required String platformId, required String label, String? note});
  Future<void> update(Account account);                    // 只改 label/note
  Future<void> delete(String accountId);                   // 同时清本机会话
}

abstract interface class SubscriptionRepository {
  Stream<List<SubscriptionView>> watchHome();              // 已按 nextDueDate 升序，含 alertLevel、platform、account
  Stream<SubscriptionView?> watch(String id);
  Future<Subscription> upsert(SubscriptionDraft draft);    // draft 校验在 domain
  Future<void> delete(String id);
  /// 续费一期（§3.2），价格未知也可用；返回续费前的到期日，供"撤销"
  Future<LocalDate> renewOnePeriod(String id);
  /// 只改到期日（撤销续费用），并把 nextDueDate 记入 manualFields
  Future<void> setNextDueDate(String id, LocalDate due);
}

/// 设备级键值设置（外观、提醒全局设置等），只存本机，不同步
abstract interface class DeviceSettingsStore {
  Stream<Map<String, Object?>?> watchJson(String key);
  Future<void> putJson(String key, Map<String, Object?>? value);   // null = 删除
}

abstract interface class CostSummaryService {
  Stream<List<MonthlyTotal>> watchMonthlyTotals();         // 按币种（排除 isBundled）
}

abstract interface class SyncService {
  /// notConfigured | signedOut | idle | syncing | offline | error | cloudUnavailable
  /// 已登录变体（idle/syncing/offline/error/cloudUnavailable）均携带 email 与 lastSyncedAt；
  /// SyncState 提供便捷 getter：`String? get email`、`DateTime? get lastSyncedAt`。
  Stream<SyncState> watchState();
  /// 失败时抛 SyncAuthException（SyncAuthErrorKind + 可选 retryAfter）
  Future<void> sendOtp(String email);
  /// 失败时抛 SyncAuthException（SyncAuthErrorKind + 可选 retryAfter）
  Future<void> verifyOtp(String email, String code);
  /// 仅退出云端登录，不删本机数据与平台登录态；即使离线也不抛异常
  Future<void> signOut();
  /// 不抛异常，失败通过 watchState（error / offline / cloudUnavailable）反映
  Future<void> syncNow();
}

abstract interface class ReaderService {
  /// 登录页参数：sessionKey、loginUrl、allowedHosts、isLoggedIn(Uri)。
  /// 前端用它渲染 SessionWebView 和自己的顶栏（设计 04 §4），检测到已登录后调 refresh
  Future<LoginSpec> prepareLogin(String accountId);
  Future<void> logout(String accountId);                   // 清除本机会话（SessionWebView.clear）
  Future<ReadResult> refresh(String accountId);
  /// 返回未自动应用的冲突字段；空列表表示已全部应用
  Future<List<FieldConflict>> applySnapshot(String accountId, SubscriptionSnapshot s);
  Future<void> resolveConflict(String subscriptionId, String field, {required bool useRead});
}

abstract interface class ReminderService {
  Future<bool> ensurePermission();
  Future<void> rescheduleAll();
  Future<void> sendTestNotification();                     // 5 秒后
  Stream<List<PlannedReminder>> watchUpcoming(Duration window); // "即将到来的提醒"，默认 14 天
  Stream<ReminderSettings> watchSettings();               // 设备级
  Future<void> updateSettings(ReminderSettings s);
  Future<void> debugFireIn(Duration d);                    // 仅 debug 构建
}
```

`SubscriptionView` = Subscription + Platform + Account + daysLeft + alertLevel + monthlyCostMinor。

§13 用到的辅助类型（LoginResult、SubscriptionDraft、MonthlyTotal、SyncState、SyncAuthException、PlannedReminder、ReminderSettings、FieldConflict、SubscriptionSnapshot）以骨架代码 `lib/domain/entities/`、`lib/data/repositories/sync_state.dart` 和 `lib/data/repositories/sync_auth_exception.dart` 为准。实体 `Platform` 与 `dart:io` 的 `Platform` 同名，导入 dart:io 时用 `hide Platform` 或前缀。

### 13.2 V2 新增冻结接口契约

#### 1. 外观设置契约（`DeviceSettingsStore` 键 `'appearance'`，仅本机不同步）

- **出厂默认**：`ThemeMode.dark`（Obsidian 深色专业主题；`lib/app/appearance.dart` 当前默认即返回 `ThemeMode.dark`）。
- **V2 4 模式扩展（W4 前端实现）**：`AppAppearanceMode` 支持 `dark`（默认） | `light` | `system` | `scheduled`。
  - 持久化 JSON 结构：`{"mode": "dark"|"light"|"system"|"scheduled", "dayStartMinutes": 420, "dayEndMinutes": 1140}`（默认白天窗口 07:00–19:00，即 `420`–`1140` 分钟）。
  - `scheduled` 模式下依据本机 `DeviceTimeZone` 与 `system_time_events` 在白天窗口自动切换浅色、其余时段自动切换深色。

#### 2. W1 `session_webview` Pigeon 冻结签名（`plugins/session_webview/pigeon/messages.dart`）

```dart
// Pigeon IDL 中 @HostApi() 方法标 @async，生成的 Dart HostApi 签名为 Future<T>：
//   Future<String> runSteps(String sessionKey, String stepsJson, List<String> allowedHosts)
//   Future<void> clear(String sessionKey)
//   Future<bool> fillCredential(int viewId, String expectedOrigin, String username, String password)

@HostApi()
abstract class SessionWebViewHostApi {
  @async
  String runSteps(
    String sessionKey,
    String stepsJson,
    List<String> allowedHosts,
  );

  @async
  void clear(String sessionKey);

  /// 在原生校验 mainFrame.securityOrigin == expectedOrigin 且可见密码框满足
  /// width >= 24 && height >= 16 后自动填入凭据；成功返回 true。
  @async
  bool fillCredential(
    int viewId,
    String expectedOrigin,
    String username,
    String password,
  );
}

@FlutterApi()
abstract class SessionWebViewEventsApi {
  void onUrlChanged(int viewId, String url);
  void onBlockedThirdPartyAuth(int viewId, String providerHost);
  void onLoginFormDetected(int viewId, String origin, bool hasPasswordField);
  void onCredentialSubmitted(
    int viewId,
    String origin,
    String username,
    String password,
  );
}
```

#### 3. W1 本机自动填入凭据库冻结签名（`lib/data/repositories/credential_vault.dart`）

```dart
/// 仅存本机 OS 钥匙串（ThisDeviceOnly），零云同步、零明文降级。
final class SavedCredentialMeta {
  const SavedCredentialMeta({
    required this.id,
    required this.origin,
    required this.username,
    this.accountId,
    required this.updatedAt,
  });

  final String id;
  final String origin;      // 规范 origin：https://host[:port]
  final String username;
  final String? accountId;
  final DateTime updatedAt;
}

final class CredentialSecret {
  const CredentialSecret({
    required this.meta,
    required this.password,
  });

  final SavedCredentialMeta meta;
  final String password;

  @override
  String toString() => 'CredentialSecret(meta: $meta, password: ***)';
}

abstract interface class CredentialVault {
  Future<bool> isAvailable();
  Stream<List<SavedCredentialMeta>> watchAll();
  Future<List<SavedCredentialMeta>> listAll();
  Future<List<SavedCredentialMeta>> listForOrigin(
    String origin, {
    String? preferredAccountId,
  });
  Future<CredentialSecret?> readForAutoFill({
    required String origin,
    String? accountId,
  });
  Future<CredentialSecret?> readById(
    String credentialId, {
    required String expectedOrigin,
  });
  Future<SavedCredentialMeta> saveOrUpdate({
    required String origin,
    required String username,
    required String password,
    String? accountId,
  });
  Future<void> delete(String credentialId);
  Future<void> deleteAll();
}
```

#### 4. V2 L1 直连密钥库与三源更新接口（概要）

```dart
/// L1 直连密钥存储（VPN 订阅链接 / DeepSeek API Key），仅存本机钥匙串 ThisDeviceOnly，永不同步。
abstract interface class DirectSecretVault {
  Future<bool> isAvailable();
  Future<String?> readSecret({required String accountId, required String channel});
  Future<void> writeSecret({required String accountId, required String channel, required String secret});
  Future<void> deleteSecret({required String accountId, required String channel});
}

/// 三源（cnb.cool -> Gitee -> GitHub）Release 资产校验与更新服务（§11.2）。
abstract interface class MultiSourceUpdater {
  Future<AppUpdateCheckResult> checkAppUpdate();
  Future<RuleRefreshReport> checkRuleUpdates();
}
```

---

## 14. 任务拆分（第一阶段）

顺序：A0 → (前端线 ∥ 后端线) → 集成 → 测试验收。

| # | 任务 | 线 | 依赖 | 对应验收 |
|---|---|---|---|---|
| A0 | 骨架：`flutter create`（iOS/macOS）、依赖、目录、主题占位、接口与假实现、domain 实体 | 架构师 | Flutter 已装 | 1 |
| A1 | domain：到期日推算、预警等级、月费汇总 + 单测 | 后端（架构师审） | A0 | 2、3 |
| B1 | drift 本地库与仓储实现 | 后端 | A0 | 2 |
| B2 | Supabase 迁移、RLS、RLS 测试 | 后端 | A0；**需用户创建 Supabase 免费项目**（注册外部账号，先报告PM） | 5 |
| B3 | SyncEngine + OTP 登录 | 后端 | B1、B2 | 5 |
| B4 | ReminderPlanner/Scheduler + 调试触发 | 后端 | A1、B1 | 4 |
| B5 | session_webview 原生插件（iOS/macOS） | 后端（原生） | A0 | 6 |
| B6 | RuleEngine + 验签 + ChatGPT、Claude、RunningHub 三条规则 | 后端 | B5；需要用户提供三个平台的测试账号自行登录 | 6 |
| F1 | 主题与设计令牌（浅/深色），基于 UX/UI 规范 | 前端 | A0、UX 规范 | 1 |
| F2 | 首页：排序列表、红黄绿、月费汇总、空状态 | 前端 | A0（假数据） | 3 |
| F3 | 平台/账号管理、多账号 | 前端 | A0 | 2 |
| F4 | 订阅录入/编辑（周期选择、到期日自动推算预览） | 前端 | A1 | 2 |
| F5 | 读取流程页（登录 WebView、结果确认、错误态） | 前端 | B5 接口 | 6 |
| F6 | 设置：云同步登录、通知、外观 | 前端 | B3 接口 | 4、5 |
| I1 | 集成：替换假实现、端到端联调 | 前后端 | 以上 | 1–6 |
| T1 | 按 6 条验收标准测试；两台设备同步用 iOS 模拟器 + macOS | 测试 | I1 | 1–6 |

---

## 15. 风险与取舍

| 风险 | 影响 | 应对 |
|---|---|---|
| 平台接口变化/反爬 | 读取失效 | 规则在线更新；失败显示"需要重新登录/规则待更新"，不影响手动录入 |
| 规则被篡改窃取登录态 | 高（安全） | 只允许声明式步骤 + host 白名单 + Ed25519 验签 |
| 第三方 OAuth 登录（如用 Google 登录 ChatGPT）在内嵌 WebView 被拒 | 部分账号无法读取 | 文档告知改用邮箱密码登录；必要时以后用 ASWebAuthenticationSession 另想办法 |
| iOS 后台刷新不保证每天 | "每天自动刷新"打折 | 打开 App 时补刷；本地通知基于已知到期日，不依赖刷新 |
| Supabase 免费项目一周不访问会暂停 | 同步中断 | 本地优先；设置页提示；以后可加定时访问（需用户同意） |
| 未签名 macOS 钥匙串/通知权限 | 开发期功能受限 | 用本地临时签名；TestFlight 前由用户注册开发者账号 |
| 多币种汇总无汇率 | 汇总不是单一数字 | 第一阶段按币种分行，后续接免费汇率源 |
| WKWebsiteDataStore(forIdentifier:) 要 iOS 17/macOS 14 | 老系统不支持 | 内测用户设备都较新，可接受 |

备选方案记录：
- WebView 隔离用 Cookie 导入导出 —— 否决（见 §7）。
- 同步用 Firebase Firestore —— 否决：已定 Supabase；且 Firestore 免费额度按读写次数计，不利于 Realtime 场景。
- 本地库用 Isar/Hive —— 否决：维护状态不稳 / 不适合关系查询，drift 更稳。

---

## 16. 已确认决定（2026-12-17，研发团队PM）

1. 预警阈值默认值：红 ≤3 天、黄 4–7 天、绿 >7 天。
2. 月费汇总按币种分行显示，第一阶段不做汇率换算。
3. Supabase 免费项目由用户本人注册；Project URL 和 **Publishable key**（`sb_publishable_...`，不用即将弃用的旧版 `anon` JWT key）不进仓库，放本机 git-ignored 的 `config/supabase.local.json` 并通过 `--dart-define-from-file=config/supabase.local.json` 注入（详见 `docs/supabase-setup.md`）。团队不需要也绝不索取 Secret key 或数据库密码，SQL 迁移由项目所有者在 Dashboard SQL Editor 手工执行。
4. ChatGPT、Claude、RunningHub 的读取联调由用户本人在 App 里登录。
5. 第一阶段不接 FCM，只预留 `devices` 表和 `PushService` 接口；到期提醒用本地通知。
6. 最低系统版本 iOS 17、macOS 14。
7. 第一阶段平台图标只用字母图标（monogram + 品牌色），`iconUrl` 留空；用户自选图片只存本机，不同步；自选 emoji 随自建平台同步。
8. 与设计规范 docs/design 对齐（2026-12-17）：读取结果与手动值冲突时不静默覆盖；提醒设置为设备级；同一时刻多条提醒合并；没有推送时所有设备都会提醒。
9. 关闭了自动续费的订阅照常提醒，只有已暂停的订阅默认不提醒（研发团队PM，2026-12-17）。
10. 骨架评审后修订（2026-12-17）：Riverpod 3；到期日用 LocalDate；价格和币种可为空（未知价格不计入汇总）；未登录时 userId 为空、登录时回填；本地修改时间与服务端 updated_at 分开存。
11. 接口补充（2026-12-17，前端第二批提出）：SubscriptionRepository 加 renewOnePeriod、setNextDueDate；新增 DeviceSettingsStore 接口；ReaderService.openLogin 改为 prepareLogin（返回 LoginSpec，登录页 UI 由前端负责）并加 logout；ReadResult 加 ReadNoSubscription。
12. 接口补充（2026-12-17，F6 云同步界面）：`SyncState` 新增 `notConfigured` 与 `offline` 变体，全部已登录变体（`idle` / `syncing` / `offline` / `error` / `cloudUnavailable`）携带 `email` 与 `lastSyncedAt`，并提供 `email` / `lastSyncedAt` 便捷 getter（界面只看 `watchState`，不直接读 `AppEnv.hasSupabase`）；新增 `lib/data/repositories/sync_auth_exception.dart`（`SyncAuthException` + `SyncAuthErrorKind` 7 项枚举及可选 `retryAfter`，仅 `sendOtp`/`verifyOtp` 抛出，`syncNow` 失败反映在 `watchState`，`signOut` 不抛异常）；`SUBTRACK_FAKE_DATA=false` 时在 B3 合入前统一注入 `LocalOnlySyncService`（仅发 `notConfigured`），仅 `SUBTRACK_FAKE_DATA=true` 使用 `InMemorySyncService`；登出只退出云端登录，保留本机订阅、账号、平台记录、设备设置与已保存 WebView 登录，不删除云端数据，未同步修改留待下次登录后上传。
13. V2 默认深色与 4 模式外观（2026-12-17，PM 确认）：`Appearance`（`DeviceSettingsStore` 键 `'appearance'`，仅本机不同步）出厂默认改为 **`ThemeMode.dark`**（Obsidian 深色专业主题）；V2 在此基础上扩展 4 模式 `dark`（默认） | `light` | `system` | `scheduled`（`dayStartMinutes` 默认 `420` [07:00]，`dayEndMinutes` 默认 `1140` [19:00]，基于 `DeviceTimeZone` / `system_time_events` 在白天切浅色、夜间切深色，由 W4 前端落地 UI 与定时切换）。
14. V2 `SessionWebView` 交互修复、合规红线与本机自动填入（2026-12-17，PM 确认）：补齐 `EagerGestureRecognizer`、macOS `firstResponder` 与未裁剪 PlatformView、子弹窗 `WKWebView`（`createWebViewWith` + `javaScriptCanOpenWindowsAutomatically = true` + `targetFrame == nil`）、`alert/confirm/prompt` 及 `onBlockedThirdPartyAuth(viewId, providerHost)` 即时引导条；严禁绕过/破解 CAPTCHA，严禁伪造 User-Agent 绕过 Google OAuth `403 disallowed_useragent`。本机钥匙串自动填入采用**用户确认的自动填入模式**（`CredentialVault`，`ThisDeviceOnly`，零云同步、零明文降级），原生双校验 `mainFrame.securityOrigin` 与可见输入框尺寸（`width >= 24 && height >= 16`、非隐藏/透明）后自动填入并弹出毛玻璃提示条 `"已自动填入 <账号>"`（多凭据带切换）；表单提交通过 `forMainFrameOnly: true` 捕获并弹窗确认保存，销毁时清内存草稿。W1 Pigeon 与 `CredentialVault` 冻结签名见 §13。
15. V2 四大分类与 L1/L2/L3 读取通道（2026-12-17，PM 确认）：主分类收敛为 `ai_tools`、`video`、`music`、`vpn` + `other`（历史 `'ai' -> 'ai_tools'`、`'storage' -> 'other'`）。L1 直连密钥通道（`DirectSecretVault`，本机钥匙串 `ThisDeviceOnly`）支持 VPN `Subscription-Userinfo`（`HEAD` + 4KB 中止 `GET`，`expire=0 -> noExpiry = true`）与 DeepSeek API `GET https://api.deepseek.com/user/balance`（`quotaUnit = balanceMinor`）；L2 规则读取覆盖 9 个内置平台（`chatgpt`、`claude`、`runninghub`、`cursor`、`midjourney`、`perplexity`、`netflix`、`bilibili`、`spotify`）+ 参数化 `tpl_v2board`（`/api/v1/user/getSubscribe`，仅注入用户精确 `https://host`）；L3 通过 `assets/platforms.json` + OTA `rules/index.json`（`schema: 2`）提供全量主流目录与 `planPresets`。
16. V2 打包/赠送、无固定到期与用量四元组及 `0002` 增量迁移（2026-12-17，PM 确认）：`subscriptions` 扩展 `source`（新增 `subUrl`、`apiKey`）、`is_bundled`/`bundled_with`（`isBundled=true` 不计入 `countsTowardsMonthlyTotal` 但保留到期提醒）、`no_expiry` 以及整数用量四元组（`quota_unit` / `quota_used` / `quota_total` / `quota_currency`），通过 `coalesce` 跨列约束规避 SQL NULL 三值陷阱；`custom_platforms` 新增 `category` 与枚举专用 `read_channel`（严禁存链接或密钥）。迁移与只读校验脚本落盘 `supabase/migrations/0002_v2_categories_quota_and_bundles.sql` 与 `0002_verify_v2_schema.sql`，保持 `0001` 软删除与最小权限基线。
17. V2 双仓库三源 Release 资产分发（2026-12-17，PM 确认）：`cnb.cool`、`github.com` 使用 `a1meon/subtrack`（Private 源码仓）与 `a1meon/subtrack-releases`（Public 零源码产物仓），`gitee.com` 对应为 `a1meon_admin/subtrack` 与 `a1meon_admin/subtrack-releases`。为规避 Gitee `/raw/main/` `403` 防盗链，三源统一从 Release 资产下载（P1 CNB `/-/releases/download/latest/` → P2 Gitee API v5 取 `tag_name` 再下 `/releases/download/<tag_name>/` → P3 GitHub `/releases/latest/download/`），HTTP 客户端允许 HTTPS `302`/`307` CDN 重定向，以 Ed25519 签名（`APP_UPDATE_PUBLIC_KEY`）+ SHA-256 + 版本单调性防篡改。macOS 验签后 `NSWorkspace.shared.open` 挂载 `.dmg` 并支持一键退出；iOS 遵守只读沙盒仅提示并按 `testflight.apple.com` / `apps.apple.com` 白名单跳转。
