# SubTrack 独立 Mac 版

适用于 Apple 芯片、macOS 14 及以上。沿用 `app.subtrack.maclocal` 沙盒内的 `Library/Application Support/SubTrack/subscriptions_mac.sqlite`。始终用新的目录交付，旧应用保留。相同标识的两个版本不要同时运行。不要移除容器。

## 账户和导入

- 「云同步」使用与标准版相同的邮箱登录和同步引擎：在手机或电脑上点最新一封邮件里的 Sign in，这台 Mac 会在几秒内自动登录，两边显示相同的编号。也能输入 6–10 位验证码，或粘贴邮件中的原始链接。已使用和已过期的链接会明确提示重新发送。
- 邮件链接经 `login-relay` Edge Function 中转，部署步骤见 `docs/supabase-setup.md` §2.5。项目的 Redirect URLs 须包含 `https://<项目>.supabase.co/functions/v1/login-relay/*` 和 `subtrack-maclocal://auth-callback`。登录会话保存在本机登录钥匙串，重启后仍然有效，不可用时退回沙盒内的偏好文件。请求跟随系统代理。
- 登录后，本机订阅、账号备注与自定义平台会上传到该账号并与其他设备同步。平台登录会话、密码和链接始终留在本机。未登录时一切只在本机。退出登录保留本机与云端数据。
- 支持的平台可选「登录并自动读取」：在应用内打开该平台官方登录页，登录后在本机读取套餐和到期日，确认后保存。每个账号使用独立的本机网页会话，删除账号时一并清除。本版不保存平台密码，也不支持在应用内用 Google、Apple 等第三方账号登录。
- 在添加或编辑订阅时，支持的平台提供官方账单页快捷入口。复制一份账单文字或截图，点击「粘贴账单识别」。本机 Vision 和解析器尝试识别套餐、金额、周期、续费日期。不保存原文或图片。检查未识别项与币种，确认后自行保存。

## 构建

在仅含源文件及已解析依赖的临时副本执行。需要 Flutter macOS release 缓存、系统 SQLite（临时副本的 sqlite3 hook 设为 `source: system`）、匹配的原生 Runner 和插件。构建目录需位于 APFS。将 `PUBLIC_CLIENT_CONFIG` 指向未纳入版本管理的公开客户端配置文件。不要使用特权密钥。两项公开配置会编入应用。

```sh
bash tool/mac_standalone/assemble.sh "$WORK/output" "$PUBLIC_CLIENT_CONFIG"
python3 -IB tool/mac_standalone/package.py "$RUNNER_CONTENTS" "$WORK/output" "$WORK/SubTrack.app" "$PUBLIC_CLIENT_CONFIG"
```

`RUNNER_CONTENTS` 可用 `flutter build macos --release` 产物的 `Contents`，须由当前 `macos/Runner` 源码构建，旧外壳不能接收登录链接。

封包使用 Apple Silicon 引擎、应用代码、窗口及 Vision 辅助库和原生依赖。窗口保留关闭、最小化、全屏与拖动。仅本机 ad hoc 签名，启用 App Sandbox 及登录所需的网络客户端权限。脚本拒绝已存在的应用路径，验证签名、权限、SQLite、本机标识、登录和导入代码。

## 离线回归

```sh
flutter --no-version-check --suppress-analytics test --no-pub --concurrency=1 \
  --dart-define-from-file=tool/mac_standalone/flags.json \
  --dart-define=SUBTRACK_MAC_AUTH_ORIGIN=https://fixture.supabase.co \
  --dart-define=SUBTRACK_MAC_AUTH_PUBLIC_KEY=sb_publishable_REPLACE_ME \
  test/standalone/mac_email_auth_test.dart test/standalone/mac_persistence_test.dart test/standalone/billing_import_test.dart test/standalone/blocked_login_test.dart
```

使用虚构响应和独立空数据库。测试不能代替真实邮箱往返与真实账单验收。
