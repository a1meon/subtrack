import 'package:session_webview/session_webview.dart';

/// Abstraction over `SessionWebViewClient` so the rule engine can be tested
/// offline with fake executors and local HTTP servers without a native
/// WKWebView host.
abstract interface class StepExecutor {
  Future<Map<String, Object?>> runSteps(
    String sessionKey,
    List<Map<String, Object?>> steps, {
    required List<String> allowedHosts,
  });

  Future<void> clear(String sessionKey);
}

/// Production [StepExecutor] backed by the `session_webview` native plugin.
class SessionWebViewStepExecutor implements StepExecutor {
  const SessionWebViewStepExecutor([
    this._client = const SessionWebViewClient(),
  ]);

  final SessionWebViewClient _client;

  @override
  Future<Map<String, Object?>> runSteps(
    String sessionKey,
    List<Map<String, Object?>> steps, {
    required List<String> allowedHosts,
  }) => _client.runSteps(sessionKey, steps, allowedHosts: allowedHosts);

  @override
  Future<void> clear(String sessionKey) => _client.clear(sessionKey);
}
