import 'dart:convert';

import '../session_webview_platform_interface.dart';

/// Headless operations and autofill bridge on an account's isolated web
/// session (§7).
class SessionWebViewClient {
  const SessionWebViewClient();

  /// Runs declarative rule [steps] (docs/architecture.md §3.3) in an
  /// off-screen WKWebView that uses the data store identified by
  /// [sessionKey]. Every URL host must be in [allowedHosts] (exact host or
  /// `*.example.com`; https only; main-frame redirects included).
  ///
  /// Step types and their result objects:
  ///
  /// - `navigate` {url, waitFor?: {selector?, urlMatches?}} → {url, status?}
  /// - `fetchJson` {url, method?, headers?, body?, extract: {name: r'$.path'}}
  ///   → extracted names + `_status`; runs in the page of the URL's host
  ///   with `credentials: 'include'`.
  /// - `domText` {selector, regex?, as?} → {text}
  /// - `extract` {from: stepId, extract: {name: r'$.path'}} → names
  ///
  /// Common fields: `id`, `type`, `timeoutMs` (default 20000), `sensitive`
  /// (names kept native-side: usable in later steps as `{{stepId.name}}`
  /// in url/headers/body, never returned).
  ///
  /// Returns `{stepId: {name: value}}` without sensitive values. Throws a
  /// [PlatformException] whose `code` is one of `invalidSessionKey`,
  /// `invalidSteps`, `unsupportedStep`, `hostNotAllowed`, `templateError`,
  /// `timeout`, `navigationFailed`, `fetchFailed`, `needsLogin` (HTTP
  /// 401/403), `httpError`, `notJson`, `scriptFailed`, with
  /// `details = {stepId, status?}`.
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
    return (jsonDecode(raw) as Map<String, Object?>?) ?? const {};
  }

  /// Deletes all cookies, storage and caches of [sessionKey]
  /// (`WKWebsiteDataStore.remove(forIdentifier:)`). Must be called when an
  /// account is deleted. Fails with code `sessionInUse` while a
  /// [SessionWebView] or a running [runSteps] uses the session.
  ///
  /// Does not remove Keychain credentials; those stay on device for re-login
  /// autofill until explicitly deleted via the credential vault.
  Future<void> clear(String sessionKey) =>
      SessionWebViewPlatform.instance.clear(sessionKey);

  /// Fills [username] and [password] into a visible login form in the active
  /// visible [SessionWebView] identified by [viewId], after natively
  /// re-verifying that the current authoritative main-frame origin matches
  /// [expectedOrigin].
  ///
  /// Returns `true` when a visible password input was filled; never clicks
  /// submit.
  Future<bool> fillCredential({
    required int viewId,
    required String expectedOrigin,
    required String username,
    required String password,
  }) => SessionWebViewPlatform.instance.fillCredential(
    viewId,
    expectedOrigin,
    username,
    password,
  );
}
