import 'dart:convert';

import '../session_webview_platform_interface.dart';

/// Headless operations on an account's isolated web session (§7).
class SessionWebViewClient {
  const SessionWebViewClient();

  /// Runs declarative rule [steps] (docs/architecture.md §3.3) in an
  /// off-screen WKWebView that uses the data store identified by
  /// [sessionKey]. Every URL host must be in [allowedHosts].
  ///
  /// Returns the extracted values keyed by step id. Values marked
  /// `sensitive` by the rule stay in memory only and must never be logged.
  Future<Map<String, Object?>> runSteps(
    String sessionKey,
    List<Map<String, Object?>> steps, {
    required List<String> allowedHosts,
  }) async {
    final raw = await SessionWebViewPlatform.instance.runSteps(
      sessionKey,
      jsonEncode(steps),
      allowedHosts,
    );
    // TODO(B5): define the result schema together with the RuleEngine.
    return (jsonDecode(raw) as Map<String, Object?>?) ?? const {};
  }

  /// Deletes all cookies, storage and caches of [sessionKey]
  /// (`WKWebsiteDataStore.remove(forIdentifier:)`). Must be called when an
  /// account is deleted.
  Future<void> clear(String sessionKey) =>
      SessionWebViewPlatform.instance.clear(sessionKey);
}
