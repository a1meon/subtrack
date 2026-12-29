# SubTrack 独立 iPhone 版

目标为 iOS 17 或以上的 arm64 iPhone。保留独立应用标识 `app.subtrack.localtest.wvhqxs0e` 与 `Library/Application Support/SubTrackLocalTrial/subscriptions-local.sqlite`。与原版和早期内存版分开。删除应用会丢失本机数据，此目录不参加系统备份。升级时需用相同团队和标识进行覆盖更新，先核对手头安装包。

## 功能与边界

- 沿用本机订阅、账号标签、分类、搜索、统计、自定义图标和外观。通过本机通知插件安排到期提醒。通知需要用户在设备上允许。
- 登录与导入操作和 [Mac 版](../mac_standalone/README.md) 相同。本端回跳为 `subtrack-ioslocal://auth-callback`。用同一设备发起登录、点新邮件中的 Sign in，保留当前登录页。账户认证只影响内存中的身份状态，不能触发订阅上传。
- 不启动模拟同步、云端数据服务、自动更新、内嵌网页登录或凭据存储。保留旧模拟文件且不打开。只点击「粘贴账单识别」才读取剪贴板的文字或图片，图片在本机识别。请先核对币种及日期再保存。

## 构建与检验

```sh
python3 -IB tool/local_ios/build.py "$NEW_OUTPUT_DIR" "$PUBLIC_CLIENT_CONFIG"
```

必须提供新输出目录与已有公开配置文件。使用本机已缓存的 Flutter release 引擎、通知插件、系统 SQLite 和 iPhoneOS SDK。仅将项目地址和客户端公开密钥编入应用，禁止特权凭据。脚本在临时目录中隔离构建，验证设备架构、各二进制文件未签名、归档逐字节一致、独立标识与回跳以及配置范围。未签名文件不可直接安装。

```sh
flutter --no-version-check --suppress-analytics test --no-pub --concurrency=1 \
  --dart-define-from-file=tool/local_ios/local-flags.json \
  --dart-define=SUBTRACK_MAC_AUTH_ORIGIN=https://fixture.supabase.co \
  --dart-define=SUBTRACK_MAC_AUTH_PUBLIC_KEY=sb_publishable_REPLACE_ME \
  test/standalone/phone_test.dart test/standalone/mac_email_auth_test.dart test/standalone/billing_import_test.dart test/standalone/blocked_login_test.dart
```

参数名称保留历史前缀以避免与正式同步客户端混用。测试覆盖四种手机尺寸、表单、隔离数据库重启、模拟认证和账单识别。旧模拟器逻辑另以默认参数运行 `test/standalone/persistence_test.dart`。真机通知、邮件往返和网页账单需分别验收。
