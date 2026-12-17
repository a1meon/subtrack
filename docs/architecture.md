# SubTrack 技术架构（第一阶段）

- 版本：v0.1（2026-12-17，研发·架构师）
- 状态：第 16 节决定已确认，待技术评审
- 依据：研发团队PM 事项「个人应用订阅管理工具：需求澄清与方案」「订阅管理 App 第一阶段：可用的 iOS 和 macOS 版」

---

## 0. 约束与目标

| 类别 | 内容 |
|---|---|
| 端 | Flutter；第一阶段 iOS（模拟器）+ macOS；后续 Android、Windows，不重写 |
| 云 | Supabase 免费版（Postgres + Auth + Realtime）；**只同步订阅记录**；一周无访问项目会暂停 |
| 隐私 | 平台登录信息（Cookie、Token、密码）**只在本机**：钥匙串 + 按账号隔离的 WebView 数据存储。任何代码路径都不得把它们写入 Supabase、日志或崩溃报告 |
| 提醒 | 本地通知：默认到期前 3 天、前 1 天各一次（可加"当天"）；每台设备各自提醒；FCM 第一阶段不接（见 §9） |
| 数据来源 | ① App 内 WebView 登录后按读取规则读取 ② 邮箱账单解析（第二阶段） ③ 手动录入兜底 |
| 分发 | 第一阶段不签名，本机运行；TestFlight 需要用户注册 Apple 开发者账号后再做 |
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
| `app` | 启动、依赖注入、路由（go_router）、主题（浅色/深色）、国际化 | 前端 |
| `features/home` | 首页列表：按到期排序、红黄绿预警、每月费用汇总 | 前端 |
| `features/subscriptions` | 订阅新增/编辑/删除，周期与到期日推算 | 前端（领域逻辑在 `domain`，双方共用） |
| `features/accounts` | 平台、账号管理（同一平台多账号），进入登录 WebView | 前端 |
| `features/reader` | 触发读取、显示读取结果与失败原因、确认后写入订阅 | 前端 |
| `features/settings` | 云同步登录、提醒设置、外观、关于 | 前端 |
| `domain` | 纯 Dart 实体、值对象、到期日推算、预警等级、费用汇总；无 Flutter 依赖，100% 单元测试 | 共用（架构师把关） |
| `data/local` | drift 数据库、DAO、迁移 | 后端 |
| `data/remote` | Supabase 客户端、DTO、远端仓储 | 后端 |
| `data/sync` | SyncEngine：变更队列、增量拉取、Realtime 订阅、冲突处理 | 后端 |
| `reminders` | 本地通知调度（flutter_local_notifications + timezone） | 后端 |
| `reader` | RuleEngine、规则下载与验签、适配器接口 | 后端 |
| `plugins/session_webview` | 原生插件（Swift，iOS/macOS 共用）：按账号隔离的 WKWebView | 后端（原生） |
| `supabase/` | SQL 迁移、RLS、RLS 测试、后续 Edge Functions | 后端 |
| `rules/` | 读取规则 JSON 源文件 + 签名脚本 | 后端 |

---

## 3. 数据模型

### 3.1 实体

```dart
// domain/entities.dart（示意，实际用 freezed）
class Platform {            // 平台目录：ChatGPT、Claude、RunningHub...
  String id;                // 稳定 slug，如 "chatgpt"
  String name;
  String monogram;          // 字母图标文字，如 "RH"（第一阶段只用字母图标，见 docs/design/03）
  String colorLight;        // 字母图标底色 #RRGGBB（浅/深色）
  String colorDark;
  String? iconUrl;          // 第一阶段留空，不联网抓图标
  String? iconEmoji;        // 用户自选 emoji（随自建平台同步）
  String? localIconPath;    // 用户自选图片，仅本机，不同步
  String? homepageUrl;
  String category;          // ai | video | music | storage | other
  bool supportsWebReader;   // 是否有读取规则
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
  DataSource source;        // manual | webReader | email
  Set<String> manualFields; // 用户手动改过的字段（planName/priceMinor/nextDueDate...），读取结果不静默覆盖
  List<int>? reminderOffsets; // null = 用全局设置；否则本订阅单独设置，如 [3,1,0]（0 = 当天）
  String? note;             // 订阅备注
  DateTime localUpdatedAt;  // 本机最后修改时间（离线也有）
  DateTime? serverUpdatedAt;// 服务端 updated_at，未同步过为 null；同步游标和冲突判断只用它
  DateTime? deletedAt;      // 软删除
}

class BillingCycle { CycleUnit unit; int count; } // unit: day | week | month | year；季度 = month×3；自定义 = 每 N 天/月
```

仅本机、不同步的字段：`Account.sessionKey`、`lastReadAt`、`readStatus`、`Platform.localIconPath`；以及设备级提醒设置（提醒时间点、每天几点、免打扰开关），每台设备各自设置。

### 3.2 领域规则（`domain`，必须有单元测试）

- **到期日推算**：`nextDue(anchor, cycle, today)` = 从 anchor 起按周期累加，取第一个 ≥ today 的日期。按月/年累加时**以锚点日为准并做月末钳制**：锚点 1/31 → 2/28(29) → 3/31，而不是 3/28。
- **自动滚动**：`autoRenew=true` 且 `nextDueDate < today` 时，打开 App 或后台刷新时自动推到下一周期；`autoRenew=false` 则标记 `expired`。
- **预警等级**（默认值，可在设置里调）：红 = 已过期或剩余 ≤ 3 天；黄 = 4–7 天；绿 = > 7 天。
- **每月费用汇总**：每条订阅折算到月：`price × 30.4375 / 周期天数`（年 = 价格/12，周 = 价格×52/12）。**按币种分别汇总**；第一阶段不做汇率换算（换算要接外部汇率源，留到后续，界面上按币种分行显示）。
- **剩余天数**按本地日历日差计算，不按 24 小时。
- **灰色（muted，只管显示颜色）**：已暂停，或已关闭自动续费且过期超过 30 天。是否发提醒另见 §8：只有已暂停的订阅默认不提醒。
- **续费一期**（左滑/通知按钮）：`nextDueDate` 按周期推一期，并把 `nextDueDate` 记入 `manualFields`。
- **账号备注**在同一平台内不可重复（本地校验 + 远端唯一索引）。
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

安全约束：
- 所有 URL 的 host 必须在 `allowedHosts` 内，引擎强制校验，包括重定向。
- `sensitive` 标记的值只在内存中传递，不落库、不写日志、不进入 `output`。
- 规则包由维护者用 Ed25519 私钥签名，App 内置公钥验签；验签失败的规则直接丢弃并回退到本地内置版本。私钥不进仓库。
- 规则包存放在 Supabase Storage 公共只读桶 `reader-rules/`，`index.json` 列出各平台最新版本；App 每天检查一次，带 ETag。
- **内置平台目录也随规则包下发**（不建远端 platforms 表）：App 自带一份 `assets/platforms.json`，`index.json`（同样签名）里每个平台带展示信息，新增平台不用发版：

规则包字段名与 Dart 实体不同（displayName→name、supportsInAppRead→supportsWebReader、color.light/dark→colorLight/colorDark），由 `PlatformCatalogEntry` DTO 转换。自建平台没有品牌色，按名称哈希取色，本地推算不同步。

```json
{ "platformId": "runninghub", "displayName": "RunningHub", "monogram": "RH",
  "color": { "light": "#2563EB", "dark": "#3B6FE0" }, "category": "ai",
  "homepageUrl": "https://…", "supportsInAppRead": true, "ruleVersion": 1 }
```

---

## 4. Supabase 表结构与 RLS

本地与远端字段一致，但**远端没有 `session_key`、没有任何凭据字段**。

```sql
-- supabase/migrations/0001_init.sql
create extension if not exists "pgcrypto";

-- 用户自建平台
create table public.custom_platforms (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  monogram text,
  icon_emoji text,                             -- 自选图片只存本机，不同步
  homepage_url text,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.accounts (
  id uuid primary key,                         -- 客户端生成
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  platform_id text not null,                   -- 内置平台 slug（见 §3.3）或 custom_platforms.id::text
  label text not null check (char_length(label) <= 60),
  note text check (char_length(note) <= 500),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.subscriptions (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  account_id uuid not null references public.accounts(id) on delete cascade,
  plan_name text not null default '',
  price_minor bigint check (price_minor >= 0),
  currency char(3),
  cycle_unit text not null check (cycle_unit in ('day','week','month','year')),
  cycle_count int not null default 1 check (cycle_count between 1 and 120),
  anchor_date date not null,
  next_due_date date not null,
  auto_renew boolean not null default true,
  status text not null default 'active' check (status in ('active','cancelled','expired','paused')),
  source text not null default 'manual' check (source in ('manual','webReader','email')),
  manual_fields text[] not null default '{}',
  reminder_offsets smallint[],                 -- null = 用设备全局设置
  note text check (char_length(note) <= 1000),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- 设备（FCM token），第一阶段只建表不使用
create table public.devices (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  platform text not null,               -- ios | macos | android | windows
  fcm_token text,
  updated_at timestamptz not null default now()
);

create index on public.accounts (user_id, updated_at);
create unique index accounts_label_unique on public.accounts (user_id, platform_id, label) where deleted_at is null;
create index on public.subscriptions (user_id, updated_at);

-- updated_at 一律以服务端时间为准
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$ begin new.updated_at := now(); return new; end $$;
create trigger t_accounts before insert or update on public.accounts
  for each row execute function public.touch_updated_at();
create trigger t_subs before insert or update on public.subscriptions
  for each row execute function public.touch_updated_at();
create trigger t_cplat before insert or update on public.custom_platforms
  for each row execute function public.touch_updated_at();
create trigger t_devices before insert or update on public.devices
  for each row execute function public.touch_updated_at();

-- RLS
alter table public.custom_platforms enable row level security;
alter table public.accounts         enable row level security;
alter table public.subscriptions    enable row level security;
alter table public.devices          enable row level security;

create policy own_rows on public.custom_platforms for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy own_rows on public.accounts for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy own_rows on public.subscriptions for all
  using (user_id = auth.uid()
         and exists (select 1 from public.accounts a where a.id = account_id and a.user_id = auth.uid()))
  with check (user_id = auth.uid()
         and exists (select 1 from public.accounts a where a.id = account_id and a.user_id = auth.uid()));
create policy own_rows on public.devices for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Realtime
alter publication supabase_realtime add table public.accounts, public.subscriptions, public.custom_platforms;
```

认证：Supabase Auth **邮箱 + 一次性验证码（OTP）**，不用魔法链接（桌面端深链麻烦），不用第三方 OAuth（需要额外注册）。匿名不可同步，未登录时 App 完全本地可用。

RLS 验收：后端需提供一组 SQL 测试（两个测试用户互相读写对方行必须失败）。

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

## 7. 多账号 WebView 会话隔离

**方案：自写原生插件 `session_webview`（Swift，iOS/macOS 共用 darwin 实现）**，用 `WKWebsiteDataStore(forIdentifier: UUID)` 给每个账号一个持久、互相隔离的数据存储（Cookie、LocalStorage、IndexedDB 全隔离）。`Account.sessionKey` 就是这个 UUID，只存本地库。

- 要求 iOS 17+ / macOS 14+（本机 Xcode 27.3 满足；最低版本设为 iOS 17、macOS 14）。
- 插件 API（MethodChannel + PlatformView）：
  - `SessionWebView(sessionKey, initialUrl, allowedHosts)` 可见登录页组件，拦截不在白名单内的导航（OAuth 跳转的第三方域如 Google 登录需加入该平台白名单）。
  - `runSteps(sessionKey, steps)` 用离屏 WKWebView 执行规则步骤，返回 JSON。
  - `clear(sessionKey)` 调 `WKWebsiteDataStore.remove(forIdentifier:)`。
- 为什么不用现成的 `flutter_inappwebview` / `webview_flutter`：它们目前不暴露按 identifier 创建数据存储，只能共享默认存储；靠"切换前导出/导入 Cookie"做隔离不可靠（HttpOnly、IndexedDB 丢失，并发读取会串号）。
- 删除账号时必须调用 `clear`；单元/集成测试验证 A、B 两个账号登录同一平台后读取结果不同。
- 后续平台：Android 用 androidx.webkit `Profile`（多 Profile API），Windows 用 WebView2 每账号独立 `userDataFolder`；插件接口保持不变。
- 钥匙串（`flutter_secure_storage`）只放：邮箱 IMAP 应用专用密码 / Gmail OAuth refresh token（第二阶段）、Supabase 会话。**macOS 未签名运行时**钥匙串访问需要 `keychain-access-groups` 权限，开发期用 Xcode "Sign to Run Locally"（本地临时签名，不需要开发者账号）。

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
├── supabase/migrations/     # SQL 迁移、tests/ RLS 测试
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
  Stream<List<MonthlyTotal>> watchMonthlyTotals();         // 按币种
}

abstract interface class SyncService {
  Stream<SyncState> watchState();                          // signedOut | idle | syncing | error(msg) | cloudUnavailable
  Future<void> sendOtp(String email);
  Future<void> verifyOtp(String email, String code);
  Future<void> signOut();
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

§13 用到的辅助类型（LoginResult、SubscriptionDraft、MonthlyTotal、SyncState、PlannedReminder、ReminderSettings、FieldConflict、SubscriptionSnapshot）以骨架代码 `lib/domain/entities/` 和 `lib/data/repositories/sync_state.dart` 为准。实体 `Platform` 与 `dart:io` 的 `Platform` 同名，导入 dart:io 时用 `hide Platform` 或前缀。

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
3. Supabase 免费项目由用户本人注册；Project URL 和 anon key 由研发团队PM 转给架构师，放本机配置文件，不进仓库。
4. ChatGPT、Claude、RunningHub 的读取联调由用户本人在 App 里登录。
5. 第一阶段不接 FCM，只预留 `devices` 表和 `PushService` 接口；到期提醒用本地通知。
6. 最低系统版本 iOS 17、macOS 14。
7. 第一阶段平台图标只用字母图标（monogram + 品牌色），`iconUrl` 留空；用户自选图片只存本机，不同步；自选 emoji 随自建平台同步。
8. 与设计规范 docs/design 对齐（2026-12-17）：读取结果与手动值冲突时不静默覆盖；提醒设置为设备级；同一时刻多条提醒合并；没有推送时所有设备都会提醒。
9. 关闭了自动续费的订阅照常提醒，只有已暂停的订阅默认不提醒（研发团队PM，2026-12-17）。
10. 骨架评审后修订（2026-12-17）：Riverpod 3；到期日用 LocalDate；价格和币种可为空（未知价格不计入汇总）；未登录时 userId 为空、登录时回填；本地修改时间与服务端 updated_at 分开存。
11. 接口补充（2026-12-17，前端第二批提出）：SubscriptionRepository 加 renewOnePeriod、setNextDueDate；新增 DeviceSettingsStore 接口；ReaderService.openLogin 改为 prepareLogin（返回 LoginSpec，登录页 UI 由前端负责）并加 logout；ReadResult 加 ReadNoSubscription。
