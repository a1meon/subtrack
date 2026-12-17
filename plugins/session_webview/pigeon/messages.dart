import 'package:pigeon/pigeon.dart';

// Interface between Dart and the shared darwin (iOS/macOS) implementation.
// See docs/architecture.md §7. After editing, run:
//   dart run pigeon --input pigeon/messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'session_webview',
    dartOut: 'lib/src/messages.g.dart',
    swiftOut: 'darwin/session_webview/Sources/session_webview/Messages.g.swift',
  ),
)
@HostApi()
abstract class SessionWebViewHostApi {
  /// Runs declarative reader steps in an off-screen WKWebView bound to the
  /// `WKWebsiteDataStore(forIdentifier: sessionKey)` store.
  ///
  /// [stepsJson] is a JSON array of rule steps (§3.3); the result is a JSON
  /// object keyed by step id.
  @async
  String runSteps(
    String sessionKey,
    String stepsJson,
    List<String> allowedHosts,
  );

  /// Removes the data store for [sessionKey]
  /// (`WKWebsiteDataStore.remove(forIdentifier:)`).
  @async
  void clear(String sessionKey);
}

@FlutterApi()
abstract class SessionWebViewEventsApi {
  /// Called by the visible login view whenever its main-frame URL changes.
  void onUrlChanged(int viewId, String url);
}
