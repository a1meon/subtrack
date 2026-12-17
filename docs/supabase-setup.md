# SubTrack Supabase 配置与离线迁移指南

本指南定义 SubTrack 的客户端配置约定（非 Git 追踪）以及在 Supabase Dashboard 中手工执行数据库迁移与校验的流程。

> **安全原则**
> - **绝不提交任何真实密钥或项目配置到 Git**：`config/supabase.local.json` 和 `.env*.local` 均已加入 `.gitignore`，禁止把 `SUPABASE_URL`、`SUPABASE_PUBLISHABLE_KEY` 硬编码到 Dart、Swift、`Info.plist` 或 `xcconfig` 中。
> - **团队永不索取也不需要 Secret Key（`sb_secret_...` / `service_role`）或数据库密码**：所有数据库 DDL/RLS 均由项目所有者本人在 **Supabase Dashboard → SQL Editor** 中粘贴执行。
> - **云端只存订阅记录元数据**：平台登录凭据、密码、Cookie、WebView 会话（`session_key`）及平台 Token 均严格留在本机，严禁进入任何 Supabase 表。

---

## 1. 客户端配置约定

### 1.1 使用新的 Publishable Key（非旧版 `anon` JWT Key）

- 本项目统一使用 Supabase 新的 **Publishable key**（前缀 `sb_publishable_...`），**不使用**旧版 `anon` JWT key（Supabase 将于 2027 年初弃用）。
- Publishable key 属于客户端公开访问密钥，数据隔离完全依赖 PostgreSQL **Row Level Security（RLS）** 与角色权限（`anon` 角色对业务表零权限，只有通过邮箱 OTP 登录后的 `authenticated` 用户才能读写本人数据）。

### 1.2 本机开发（推荐：`--dart-define-from-file`）

1. 从模板复制一份本地配置（不会被 Git 追踪）：

   ```sh
   cp config/supabase.example.json config/supabase.local.json
   ```

2. 编辑 `config/supabase.local.json`，填入项目所有者提供的真实值：

   ```json
   {
     "SUPABASE_URL": "https://YOUR_PROJECT_REF.supabase.co",
     "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_REPLACE_ME"
   }
   ```

3. 启动或构建时通过 `--dart-define-from-file` 注入：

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

### 1.4 客户端代码读取规范（供 B2 / B3 实现参考）

1. **环境变量读取**（`lib/app/env.dart` 需从 A0 占位的 `SUPABASE_ANON_KEY` 迁移为 `SUPABASE_PUBLISHABLE_KEY`）：

   ```dart
   abstract final class AppEnv {
     static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
     static const String supabasePublishableKey = String.fromEnvironment(
       'SUPABASE_PUBLISHABLE_KEY',
     );

     static bool get hasSupabase =>
         supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
   }
   ```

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

---

## 3. 同步字段与表结构速查（B2 / B3 / F6 对齐）

| 云端表 | 用途 | 删除策略 | 服务端时间列 → 本机 Drift 列 | 排除的本机专用列 |
| --- | --- | --- | --- | --- |
| `public.custom_platforms` | 用户自建平台 | 软删除（`deleted_at`，禁止客户端硬删） | `updated_at` → `server_updated_at` | `local_icon_path`, `local_updated_at`, `dirty`, `synced_at` |
| `public.accounts` | 平台账号（同平台 `label` 活跃唯一） | 软删除（`deleted_at`，禁止客户端硬删） | `updated_at` → `server_updated_at` | `session_key`, `last_read_at`, `read_status`, `local_updated_at`, `dirty`, `synced_at` |
| `public.subscriptions` | 订阅记录（含单订阅 `reminder_offsets`） | 软删除（`deleted_at`，禁止客户端硬删） | `updated_at` → `server_updated_at` | `local_updated_at`, `dirty`, `synced_at` |
| `public.devices` | 第二阶段 FCM 预留（第一阶段不使用） | 允许客户端 `DELETE` 注销设备 | `updated_at` | — |

- 全局设备级设置（提醒默认提前天数、每天几点、暂停不提醒、深浅外观）仅存本机 `device_settings` 表，**不建云端表**。
- 内置平台目录随 App `assets/platforms.json` 与签名规则包下发，**不建云端 `platforms` 表**。
