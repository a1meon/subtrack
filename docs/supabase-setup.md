# SubTrack Supabase 配置与离线迁移指南

本指南定义 SubTrack 的客户端配置约定（非 Git 追踪）以及在 Supabase Dashboard 中手工执行数据库迁移与校验的流程。

> **安全原则**
> - **绝不提交任何真实密钥或项目配置到 Git**：`config/supabase.local.json` 和 `.env*.local` 均已加入 `.gitignore`，禁止把 `SUPABASE_URL`、`SUPABASE_PUBLISHABLE_KEY` 硬编码到 Dart、Swift、`Info.plist` 或 `xcconfig` 中。
> - **团队永不索取也不需要 Secret Key（`sb_secret_...` / `service_role`）或数据库密码**：所有数据库 DDL/RLS 均由项目所有者本人在 **Supabase Dashboard → SQL Editor** 中粘贴执行。
> - **云端只存订阅记录元数据**：平台登录凭据、密码、Cookie、WebView 会话（`session_key`）、VPN 订阅链接（`sub_url`）、API Key（如 DeepSeek API Key）及平台 Token 均严格留在本机（OS 钥匙串 `ThisDeviceOnly` / 独立 WebView 数据存储），严禁进入任何 Supabase 表。`public.custom_platforms.read_channel` 仅存通道类型枚举，绝不存任何密钥或链接。

---

## 1. 客户端配置约定

### 1.1 使用新的 Publishable Key（非旧版 `anon` JWT Key）

- 本项目统一使用 Supabase 新的 **Publishable key**（前缀 `sb_publishable_...`），**不使用**旧版 `anon` JWT key（Supabase 将于 2027 年初弃用）。
- Publishable key 属于客户端公开访问密钥，数据隔离完全依赖 PostgreSQL **Row Level Security（RLS）** 与角色权限（`anon` 角色对业务表零权限，只有通过邮箱 OTP 登录后的 `authenticated` 用户才能读写本人数据）。

### 1.2 本机开发（推荐：`--dart-define-from-file`）

1. 从模板复制一份本地配置（不会被 Git 追踪）：

   ```sh
   cp -n config/supabase.example.json config/supabase.local.json
   ```

2. 编辑 `config/supabase.local.json`，填入项目所有者提供的真实值：

   ```json
   {
     "SUPABASE_URL": "https://YOUR_PROJECT_REF.supabase.co",
     "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_REPLACE_ME"
   }
   ```

3. 本地验收构建使用 [README 中的构建脚本](../README.md#编译)。只有显式选择 `--sync-config` 才会加载指定文件，`--local-only` 保留本机模式。开发调试时也可通过 `--dart-define-from-file` 直接运行：

   ```sh
   flutter run -d macos --dart-define-from-file=config/supabase.local.json
   flutter run -d ios   --dart-define-from-file=config/supabase.local.json
   ```

### 1.3 CI / 命令行等价写法（`--dart-define`）

在不方便落盘 JSON 文件的 CI 或脚本环境中，可直接用单键注入（不要把真实值打印到构建日志）：

```sh
flutter build macos --debug \
  --dart-define=SUPABASE_URL="https://YOUR_PROJECT_REF.supabase.co" \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="sb_publishable_REPLACE_ME"
```

### 1.4 客户端配置与降级

1. `AppEnv.isSyncConfigured` 统一检查项目地址和客户端公开密钥。缺少字段、无效地址、空白密钥或未替换的示例值均按未配置处理。配置齐全但 SDK 初始化失败时，云同步页会单独提示启动失败。

2. **SDK 初始化参数说明**：
   - 本仓库锁定的 `supabase_flutter: 2.18.5` 已提供一等参数 `publishableKey`（且 `anonKey` 已标记 `@Deprecated`），B2/B3 应直接调用：

     ```dart
     if (AppEnv.hasSupabase) {
       await Supabase.initialize(
         url: AppEnv.supabaseUrl,
         publishableKey: AppEnv.supabasePublishableKey,
       );
     }
     ```

   - 若未来在未升级的旧版 `supabase_flutter` 2.x 中集成，旧版虽仍命名为 `anonKey`，同样可直接传入 `sb_publishable_...` 字符串。

3. **未配置时的本地降级**：
   - 当未传入 `SUPABASE_URL` 或 `SUPABASE_PUBLISHABLE_KEY`（例如单元测试、离线开发或 `SUBTRACK_FAKE_DATA=true`）时，`AppEnv.hasSupabase == false`。
   - 应用必须**跳过 `Supabase.initialize`**，不抛出异常，完整保留本机 drift SQLite 与本地通知功能；设置页中的云同步入口显示未配置/本地模式提示。

---

## 2. 手工执行数据库迁移与校验（Supabase Dashboard → SQL Editor）

迁移脚本位于 `supabase/migrations/`，设计为**可直接在 Supabase Dashboard → SQL Editor 中粘贴执行**，无需安装 Supabase CLI，无需超级用户权限，也不需要任何密钥或数据库密码。

### 2.1 执行初始化迁移

1. 登录 [Supabase Dashboard](https://supabase.com/dashboard) 并打开对应的 SubTrack 项目。
2. 在左侧菜单进入 **SQL Editor**，点击 **New query**。
3. 完整复制 [`supabase/migrations/0001_initial_sync_schema.sql`](../supabase/migrations/0001_initial_sync_schema.sql) 的内容并粘贴到编辑器中。
4. 点击 **Run** 执行。
   - 整个迁移包裹在单个事务（`begin; ... commit;`）内，若出现错误会自动回滚，不会留下半成品状态。
   - 表、索引、触发器、RLS 策略和 Realtime 发布均做幂等处理，重复执行不会损坏已有结构。

### 2.2 执行只读校验脚本

1. 在 **SQL Editor** 中新建查询（**New query**）。
2. 完整复制 [`supabase/migrations/0001_verify_schema_rls.sql`](../supabase/migrations/0001_verify_schema_rls.sql) 的内容并粘贴运行。
3. 该脚本是**纯只读单条 `SELECT` 查询**（零写入），会一次性输出 14 项检查结果。
4. 确认所有 14 行的 `status` 列均为 **`PASS`**：
   - `schema`：4 张目标表（`custom_platforms`、`accounts`、`subscriptions`、`devices`）全部存在。
   - `security`：4 张表中不存在任何敏感凭据列或本机专用列（`session_key`、`password`、`cookie`、`local_updated_at` 等）。
   - `rls`：4 张表均已开启 RLS（`rowsecurity = true`）；13 条 `authenticated` 专属策略全部到位；没有任何策略暴露给 `anon` 或 `public`。
   - `privileges`：`anon` 对 4 张表零权限；`authenticated` 对 3 张软删除同步表仅有 `SELECT/INSERT/UPDATE`（无硬 `DELETE`），对 `devices` 有 `SELECT/INSERT/UPDATE/DELETE`。
   - `triggers`：服务端时间戳与不可变审计列触发器函数 `enforce_sync_audit_columns()` 已设 `search_path = ''` 且禁止 `anon` 执行，4 张表的 `BEFORE INSERT OR UPDATE` 行触发器均已启用。
   - `indexes` / `constraints`：增量同步索引 `(user_id, updated_at)`、同平台活跃账号唯一索引 `accounts_label_unique`（`WHERE deleted_at IS NULL`）、价格/币种配对约束、同用户复合外键等全部存在。
   - `realtime`：`custom_platforms`、`accounts`、`subscriptions` 已加入 `supabase_realtime` 发布（`devices` 不在内）。

### 2.3 认证方式确认（邮箱 OTP）

依据 `docs/architecture.md §4`：
- 在 Dashboard → **Authentication → Providers → Email** 中确认启用 Email 认证（使用 6 位一次性验证码 OTP，不依赖魔法链接深链，无需接入第三方 OAuth）。
- 未登录用户完全在本地运行；登录时 `backfillLocalUserId` 将本机 `user_id IS NULL` 的行回填为当前 `auth.uid()` 后再上传。

### 2.4 执行 V2 增量迁移（0002）与只读校验

> 前提：已按 §2.1 执行 `0001_initial_sync_schema.sql` 且 §2.2 校验全部 `PASS`。同样无需 Supabase CLI、无需 Secret Key 或数据库密码。

1. **执行 V2 增量迁移**：
   - 在 **SQL Editor** 中新建查询（**New query**）。
   - 完整复制 [`supabase/migrations/0002_v2_categories_quota_and_bundles.sql`](../supabase/migrations/0002_v2_categories_quota_and_bundles.sql) 并点击 **Run**。
   - 脚本包裹在单事务（`begin; ... commit;`）内且完全幂等（`add column if not exists` + `drop constraint if exists` + 重建约束 + 重申 `0001` 最小权限基线），可安全重复执行。
   - 变更内容摘要：
     - `public.custom_platforms`：新增 `category`（默认 `'other'`，限定 `ai_tools | video | music | vpn | other`）与 `read_channel`（限定 `null | sub_url | tpl_v2board | tpl_sspanel | api_key`，**仅存通道枚举，严禁存链接或密钥**）。
     - `public.subscriptions`：更新 `subscriptions_source_chk` 加入 `subUrl` 与 `apiKey`；新增 `is_bundled`、`bundled_with`（≤ 100 字）、`no_expiry`，以及整数用量四元组 `quota_unit`、`quota_used`、`quota_total`、`quota_currency` 与两条基于 `coalesce` 的空值安全跨列不变量约束。
     - 重申 `0001` 权限基线：`anon`/`public` 零权限；`authenticated` 对三张同步表仅有 `SELECT/INSERT/UPDATE`（**无硬 `DELETE`**），对 `devices` 有 `SELECT/INSERT/UPDATE/DELETE`。
2. **执行 V2 只读校验**：
   - 在 **SQL Editor** 中新建查询（**New query**）。
   - 完整复制 [`supabase/migrations/0002_verify_v2_schema.sql`](../supabase/migrations/0002_verify_v2_schema.sql) 并运行。
   - 该脚本是 **100% 纯只读单条 `WITH ... SELECT` 查询**（零 DDL/DML），输出 13 项检查（`V2-01`–`V2-13`），列为 `check_id, check_name, status, expected, actual`。
   - 确认全部 13 行的 `status` 均为 **`PASS`**：
     - `V2-01` / `V2-02`：`custom_platforms` 与 `subscriptions` 全部 9 个 V2 新增列的数据类型、可空性与默认值符合规范。
     - `V2-03`–`V2-06`：全部 10 条 V2 CHECK 约束存在且已验证（包含 `subscriptions_source_chk` 含 `subUrl`/`apiKey`、`custom_platforms` 枚举约束、以及使用 `coalesce` 的跨列用量约束）。
     - `V2-07`：整个 `public` schema 下零禁止敏感列与本机专用列（`session_key`、`password`、`passwd`、`cookie`、`cookies`、`token`、`access_token`、`refresh_token`、`secret`、`sub_url`、`subscribe_url`、`subscription_url`、`api_key`、`local_icon_path`、`local_updated_at`、`dirty`、`synced_at` 等）。
     - `V2-08`–`V2-13`：`0001` 基线回归确认——4 表启用 RLS 且零 `anon`/`public` 策略、`anon` 零表权限、`authenticated` 对三张同步表仅有 `SIU`（无 `DELETE`/`TRUNCATE`）且对 `devices` 有 `SIUD`（无 `TRUNCATE`）、4 个审计触发器启用、`supabase_realtime` 包含三张同步表且不含 `devices`。

---

### 2.5 手机点邮件、Mac 登录（`login-relay`）

独立 Mac 版的登录链接可以在任何设备上打开。一次性登录码由 Edge Function 暂存最多 10 分钟，Mac 取走后立即删除；没有这台 Mac 保存的 PKCE 密钥，登录码无法使用。

1. 在 **SQL Editor** 运行 [`0003_login_relay.sql`](../supabase/migrations/0003_login_relay.sql)。
2. 在 **Edge Functions** 新建 `login-relay`，内容为 [`index.ts`](../supabase/functions/login-relay/index.ts)，并关闭 **Verify JWT with legacy secret**：手机浏览器打开链接时没有任何密钥。函数自行校验参数，不写日志。
3. 在 **Authentication → URL Configuration** 添加 `https://<项目>.supabase.co/functions/v1/login-relay/*`。

本地测试：`node --experimental-strip-types scripts/test_login_relay.mjs`。

注意：任何人都能用你的邮箱发起登录，点了对方发起的邮件，对方的 Mac 就会登录你的账号。只点自己刚发起的邮件。

---

## 3. 同步字段与表结构速查（B2 / B3 / F6 / V2 对齐）

| 云端表 | 用途 | 删除策略 | 服务端时间列 → 本机 Drift 列 | V2 增量同步列 | 排除的本机专用列 / 钥匙串项 |
| --- | --- | --- | --- | --- | --- |
| `public.custom_platforms` | 用户自建平台 | 软删除（`deleted_at`，禁止客户端硬删） | `updated_at` → `server_updated_at` | `category`, `read_channel`（仅枚举） | `local_icon_path`, `local_updated_at`, `dirty`, `synced_at`；L1 `sub_url` / `api_key` 仅存本机钥匙串 |
| `public.accounts` | 平台账号（同平台 `label` 活跃唯一） | 软删除（`deleted_at`，禁止客户端硬删） | `updated_at` → `server_updated_at` | — | `session_key`, `last_read_at`, `read_status`, `local_updated_at`, `dirty`, `synced_at`；自动填入凭据仅存本机钥匙串 |
| `public.subscriptions` | 订阅记录（含单订阅 `reminder_offsets`） | 软删除（`deleted_at`，禁止客户端硬删） | `updated_at` → `server_updated_at` | `source`（增 `subUrl`/`apiKey`）, `is_bundled`, `bundled_with`, `no_expiry`, `quota_unit`, `quota_used`, `quota_total`, `quota_currency` | `local_updated_at`, `dirty`, `synced_at` |
| `public.devices` | 第二阶段 FCM 预留（第一阶段不使用） | 允许客户端 `DELETE` 注销设备 | `updated_at` | — | — |

- 全局设备级设置（提醒默认提前天数、每天几点、暂停不提醒、外观 4 模式及定时切换时段）仅存本机 `device_settings` 表，**不建云端表**。
- 内置平台目录（含 `planPresets`）随 App `assets/platforms.json` 与签名 OTA 规则包（`cnb.cool` / `github.com` 为 `a1meon/subtrack-releases`，`gitee.com` 为 `a1meon_admin/subtrack-releases`）下发，**不建云端 `platforms` 表**。
