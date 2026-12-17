# SubTrack

个人应用订阅管理工具。第一阶段：Flutter，iOS（模拟器）+ macOS，本地优先，Supabase 只同步订阅记录。

- 架构：[docs/architecture.md](docs/architecture.md)
- 设计规范：[docs/design/](docs/design/README.md)

当前状态：领域算法（A1）、本地 drift 数据库（B1）、本地通知（B4）、`session_webview` 原生插件（B5）已实现；云同步（B2/B3）和读取规则（B6）仍是 `InMemory*` 假实现。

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
```

`session_webview` 原生集成测试（需联网，访问 httpbin.org；本机 `flutter test -d macos` 若报 "Failed to foreground app"，改用 `flutter run`）：

```sh
cd plugins/session_webview/example
flutter run -d macos integration_test/session_webview_test.dart
```

## 编译

```sh
flutter build macos --debug
flutter build ios --debug --no-codesign
```

终端若跑在 Rosetta（x86_64）下导致 Xcode 架构错误，用：

```sh
arch -arm64 /bin/zsh -lc 'flutter build macos --debug'
```

## 假数据模式

默认使用本机 drift 数据库和本地通知。开发界面或截图时可切回内存假实现（自带示例数据，不落库、不排通知）：

```sh
flutter run -d macos --dart-define=SUBTRACK_FAKE_DATA=true
```

`--dart-define=DEMO=rich` 会额外加入更多示例订阅；在真实数据库上只在库为空时写入一次。

## 本机配置（Supabase）

Supabase URL 和 anon key 不进仓库（架构 §16.3）：

```sh
cp lib/env/env.example.json lib/env/env.local.json   # 填入真实值；该文件已在 .gitignore
flutter run --dart-define-from-file=lib/env/env.local.json
```

不提供时 App 完全本地运行（`AppEnv.hasSupabase == false`）。

## 目录

与 [架构 §10](docs/architecture.md#10-目录结构) 一致：

| 路径 | 内容 |
| --- | --- |
| `lib/app/` | 入口组装：`app.dart`、`router.dart`（go_router）、`di.dart`（Riverpod Provider；默认接 drift/本地通知，`SUBTRACK_FAKE_DATA=true` 时接假实现）、`env.dart`、`theme/`（AppTokens ThemeExtension，浅/深色） |
| `lib/domain/` | 纯 Dart：`entities/`（freezed 实体，§3.1）、`value_objects/`（LocalDate、BillingCycle、Money、AlertLevel…）、`services/`（Clock；到期日、预警、月费汇总的签名，实现见任务 A1） |
| `lib/data/repositories/` | §13 前后端接口 + `in_memory/` 假实现（示例数据：ChatGPT 两个账号、Claude、RunningHub） |
| `lib/data/local/` `remote/` `sync/` | drift、Supabase、SyncEngine 占位（B1、B3） |
| `lib/reminders/` | ReminderPlanner（纯函数）/ Scheduler 占位（B4，§8） |
| `lib/reader/` | ReaderAdapter 接口、规则引擎/下载/验签占位（B6，§3.3、§6） |
| `lib/features/` | 页面：home、accounts、subscriptions、settings、reader |
| `lib/shared/` | 格式化、字母图标、`Secret`、日志 |
| `plugins/session_webview/` | 原生插件（darwin 共享 Swift 实现），Dart API 已定，原生 TODO（B5，§7） |
| `supabase/migrations/` | `0001_init.sql`（§4） |
| `assets/platforms.json` | 内置平台目录（§3.3） |
| `rules/` | 读取规则源文件（B6） |
| `tool/` | 开发脚本（设计令牌生成） |
