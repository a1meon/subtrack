/// Host allowlist for a reader rule (docs/architecture.md §3.3, §7).
///
/// Mirrors `HostAllowlist.swift` in `plugins/session_webview`:
/// - Entries are exact hosts (`chatgpt.com`) or a wildcard for subdomains
///   (`*.openai.com`, which does NOT match the apex `openai.com`).
/// - Only `https` URLs are allowed; `about:blank` is always allowed.
/// - Sub-frame navigations (captcha widgets, etc.) are not restricted;
///   use [allowsNavigation] when applying navigation policy.
class HostAllowlist {
  HostAllowlist(Iterable<String> hosts)
    : entries = List.unmodifiable([
        for (final raw in hosts)
          if (raw.trim().isNotEmpty) raw.trim().toLowerCase(),
      ]) {
    for (final host in entries) {
      if (host.startsWith('*.')) {
        final suffix = host.substring(1); // ".openai.com"
        if (suffix.length > 1) {
          _suffixes.add(suffix);
        }
      } else {
        _exact.add(host);
      }
    }
  }

  /// Normalized allowlist entries suitable for `SessionWebView` / `runSteps`.
  final List<String> entries;

  final Set<String> _exact = <String>{};
  final List<String> _suffixes = <String>[];

  bool get isEmpty => _exact.isEmpty && _suffixes.isEmpty;

  /// Returns whether [url] is permitted by this allowlist (`https` only,
  /// plus `about:blank`).
  bool allows(Uri? url) {
    if (url == null) return false;
    if (url.toString() == 'about:blank') return true;
    if (url.scheme.toLowerCase() != 'https') return false;
    final host = url.host.toLowerCase();
    if (host.isEmpty) return false;
    return allowsHost(host);
  }

  /// Returns whether [host] (without scheme) matches an exact or wildcard
  /// entry. Case-insensitive.
  bool allowsHost(String host) {
    final normalized = host.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    if (_exact.contains(normalized)) return true;
    for (final suffix in _suffixes) {
      if (normalized.endsWith(suffix) && normalized.length > suffix.length) {
        return true;
      }
    }
    return false;
  }

  /// Navigation policy check: intercepts ONLY main-frame navigations
  /// (including redirects). Sub-frames are always allowed.
  bool allowsNavigation(Uri? url, {required bool isMainFrame}) =>
      !isMainFrame || allows(url);
}
