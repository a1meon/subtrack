# SubTrack

个人应用订阅管理工具。第一阶段：Flutter，iOS（模拟器）+ macOS，本地优先，Supabase 只同步订阅记录。

- 架构：[docs/architecture.md](docs/architecture.md)
- 设计规范：[docs/design/](docs/design/README.md)

应用默认使用本机 Drift 数据库。云同步通过 Supabase 和 SyncEngine 实现。构建时提供有效客户端配置，登录后才会同步。未配置时仍可在「设置 → 云同步」查看本机模式。

## 环境

- Flutter 3.50.3 / Dart 3.14.3（stable）、Xcode
- 国内镜像（可选）：

  ```sh
  export PUB_HOSTED_URL=https://pub.flutter-io.cn
  export FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
  ```

- 最低系统版本：iOS 17.0、macOS 14.0（`WKWebsiteDataStore(forIdentifier:)` 需要，见架构 §7）。
- 插件走 Swift Package Manager（Flutter 默认开启），不需要 CocoaPods。

## 安装依赖

```sh
flutter pub get
```

依赖版本在 `pubspec.yaml` 中锁定为精确版本，升级走评审（架构 §11）。

## 生成代码

freezed / json_serializable / riverpod_generator / drift 的生成文件（`*.freezed.dart`、`*.g.dart`）已提交。修改带注解的类后重新生成：

```sh
dart run build_runner build --delete-conflicting-outputs
```

设计令牌由 `docs/design/tokens.json` 生成到 `lib/app/theme/design_tokens.dart`，令牌改动后：

```sh
dart run tool/generate_design_tokens.dart && dart format lib/app/theme
```

`session_webview` 插件的 Dart/Swift 通道由 pigeon 生成，改了 `plugins/session_webview/pigeon/messages.dart` 后：

```sh
cd plugins/session_webview && dart run pigeon --input pigeon/messages.dart && dart format lib pigeon
```

## 检查

```sh
dart format --output=none --set-exit-if-changed .
flutter analyze
```

## 测试

```sh
flutter test                       # 单元测试（领域、drift 仓储、提醒、日志脱敏）
cd plugins/session_webview && flutter test
cd plugins/system_time_events && flutter test
```

### 提醒相关 macOS / iOS 集成测试

```sh
# 真实 system_time_events 插件：时区解析、原生时间/时区通知流与防抖重排
flutter test integration_test/time_change_reschedule_test.dart -d macos

# 真实 flutter_local_notifications 插件：排 70 条订阅并向 OS 实查待发通知上限 60 条（二次重排不叠加）
flutter test integration_test/pending_notifications_test.dart -d macos
flutter test integration_test/pending_notifications_test.dart -d <ios-simulator-id>
```

注意事项：
- 本机 `flutter test -d macos` 若报 `"Failed to foreground app"`，改用 `flutter run -d macos integration_test/<file>.dart`；若终端在 Rosetta 下报 Xcode 架构错误，套 `arch -arm64 /bin/zsh -lc '...'`。
- `pending_notifications_test.dart` 在 iOS / macOS 上会先检查当前通知权限；未启用时仅静默请求 `provisional: true`（不弹系统授权框），在新开模拟器或未决定权限的宿主上可直接授予临时通知权限并完成 60 条断言。若此前在系统设置中手动关闭了 `subtrack` 的通知（系统设置 → 通知 → subtrack）导致请求后仍未启用，测试会输出原因并跳过断言。
- `pending_notifications_test.dart` 会在测试前后调用 `cancelAll()`，**清空本机同 bundle id（`app.subtrack.subtrack`）的所有待发本地通知**。请勿在需要保留真实待发提醒的日常设备上直接运行（正常启动或恢复 App 时会重新排程）。

### `session_webview` 原生测试与 Xcode `RunnerTests` 现状

- **纯 Swift 单测（当前临时跑法）**：Foundation-only 逻辑（`JSONPath`、`HostAllowlist`、`StepExtraction`）不依赖 Flutter/Xcode 测试宿主，直接用 `swiftc` 运行：

  ```sh
  sh plugins/session_webview/darwin/pure_tests/run.sh
  ```

- **Xcode `RunnerTests` 现状**：`plugins/session_webview/example` 的 Xcode `RunnerTests` 此前报告存在测试宿主启动崩溃问题（由 DevOps 另行跟进，未在此作为通过结论）；其中 `example/macos/RunnerTests/RunnerTests.swift` 仅保留最小冒烟检查，`example/ios/RunnerTests/RunnerTests.swift` 仍为 Flutter 模板占位（引用未实现的 `getPlatformVersion`）。原生纯 Swift 逻辑校验暂以 `darwin/pure_tests/run.sh` 为准。
- **WebKit 原生集成测试**（需联网，访问 httpbin.org；本机 `flutter test -d macos` 若报 `"Failed to foreground app"`，改用 `flutter run`）：

  ```sh
  cd plugins/session_webview/example
  flutter run -d macos integration_test/session_webview_test.dart
  ```

## 编译

本地验收使用以下入口，明确选择云同步版或仅本地版。命令只构建，不安装或发布。目标可选 `macos`、`simulator`、`ios`（未签名）。示例版本号按需调整。

```sh
python3 scripts/build-local.py macos --local-only --build-name 0.2.0 --build-number 7
python3 scripts/build-local.py ios --sync-config config/supabase.local.json --build-name 0.2.0 --build-number 7
```

脚本检查原应用标识 `app.subtrack.subtrack`、`subtrack` 回调注册与成品版本。同步版还会校验指定的客户端配置并核对成品是否包含这两个字段。漏传配置、误用示例值、使用不同应用标识的隔离预览工程都会报错。仅本地模式不会自动查找配置。直接运行不带参数的 `flutter build` 仍会生成仅本地版。

不同应用标识对应不同的本机数据目录。登录测试专用的 `app.subtrack.loginpreview` 使用独立空库，不能用来判断原应用的订阅是否存在。排查时保留两份数据，勿卸载应用或互相覆盖数据库。

### 云同步离线回归

以下测试使用内存数据库、模拟远端和无效测试域名。最后一条只测试客户端初始化、服务选择和登录界面，不发送邮件或访问真实云项目。

```sh
python3 -B -m unittest discover -s scripts -p 'test_build_local.py'
flutter test --no-pub test/data/sync test/features/settings/sync_startup_test.dart
flutter test --no-pub --dart-define=SYNC_TEST_FIXTURE=true \
  --dart-define=SUPABASE_URL=https://sync.invalid \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=offline-fixture \
  test/features/settings/sync_startup_test.dart
```

终端若跑在 Rosetta（x86_64）下导致 Xcode 架构错误，可在 `arch -arm64 /bin/zsh -l` 中重新构建。

## 假数据模式

默认使用本机 drift 数据库和本地通知。开发界面或截图时可切回内存假实现（自带示例数据，不落库、不排通知）：

```sh
flutter run -d macos --dart-define=SUBTRACK_FAKE_DATA=true
```

`--dart-define=DEMO=rich` 会额外加入更多示例订阅；在真实数据库上只在库为空时写入一次。

## 本机配置（Supabase）

Supabase URL 和 Publishable key 不进仓库（架构 §16.3，详见 [docs/supabase-setup.md](docs/supabase-setup.md)）：

```sh
cp -n config/supabase.example.json config/supabase.local.json   # 仅首次创建，保留已有文件
flutter run --dart-define-from-file=config/supabase.local.json
```

不提供时 App 完全本地运行（`AppEnv.hasSupabase == false`）。

## 目录

与 [架构 §10](docs/architecture.md#10-目录结构) 一致：

| 路径 | 内容 |
| --- | --- |
| `lib/app/` | 入口组装：`app.dart`、`router.dart`（go_router）、`di.dart`（Riverpod Provider；默认接 drift/本地通知，`SUBTRACK_FAKE_DATA=true` 时接假实现）、`env.dart`、`theme/`（AppTokens ThemeExtension，浅/深色） |
| `lib/domain/` | 纯 Dart：`entities/`（freezed 实体，§3.1）、`value_objects/`（LocalDate、BillingCycle、Money、AlertLevel…）、`services/`（Clock；到期日、预警、月费汇总的签名，实现见任务 A1） |
| `lib/data/repositories/` | §13 前后端接口 + `in_memory/` 假实现（示例数据：ChatGPT 两个账号、Claude、RunningHub） |
| `lib/data/local/` `remote/` `sync/` | Drift 数据库、Supabase 网关、双向同步引擎 |
| `lib/reminders/` | ReminderPlanner（纯函数）/ Scheduler 占位（B4，§8） |
| `lib/reader/` | ReaderAdapter 接口、规则引擎/下载/验签占位（B6，§3.3、§6） |
| `lib/features/` | 页面：home、accounts、subscriptions、settings、reader |
| `lib/shared/` | 格式化、字母图标、`Secret`、日志 |
| `plugins/session_webview/` | 原生插件（darwin 共享 Swift 实现），Dart API 已定，原生 TODO（B5，§7） |
| `supabase/migrations/` | `0001_init.sql`（§4） |
| `assets/platforms.json` | 内置平台目录（§3.3） |
| `rules/` | 读取规则源文件（B6） |
| `tool/` | 开发脚本（设计令牌生成） |
