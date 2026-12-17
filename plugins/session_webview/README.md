# session_webview

SubTrack 内部原生插件（iOS 17+ / macOS 14+，darwin 共享 Swift 实现）：为每个账号提供独立 `WKWebsiteDataStore(forIdentifier:)` 会话隔离、按域名白名单的请求提取与登录态清理（架构 §7）。

## 代码生成

修改 `pigeon/messages.dart` 后重新生成 Dart / Swift 通道代码：

```sh
dart run pigeon --input pigeon/messages.dart && dart format lib pigeon
```

## 测试

### Dart 单元测试

```sh
flutter test
```

### 纯 Swift 单测（当前临时跑法）

Foundation-only 逻辑（`JSONPath`、`HostAllowlist`、`StepExtraction`）不依赖 Flutter / Xcode 测试宿主，直接通过 `swiftc` 编译运行：

```sh
sh darwin/pure_tests/run.sh
```

### Xcode `RunnerTests` 现状

- `example/` 下的 Xcode `RunnerTests` 此前报告存在测试宿主启动崩溃问题，由 DevOps 另行跟进（本文档不作修复结论）。
- `example/macos/RunnerTests/RunnerTests.swift` 仅保留最小冒烟检查；`example/ios/RunnerTests/RunnerTests.swift` 仍为 Flutter 插件模板占位（调用未实现的 `getPlatformVersion`）。
- 在 `RunnerTests` 验证恢复前，Swift 侧单测请运行 `sh darwin/pure_tests/run.sh`。

### macOS 原生集成测试

覆盖真实 `WKWebView` 会话隔离、重定向拦截与 `extract` 脱敏（需联网访问 httpbin.org；本机 `flutter test -d macos` 若报 `"Failed to foreground app"`，改用 `flutter run`）：

```sh
cd example
flutter run -d macos integration_test/session_webview_test.dart
```
