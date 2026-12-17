/// What the login page needs to show an account's isolated web session
/// (docs/architecture.md §6, §13 `ReaderService.prepareLogin`). Built by
/// the back end from the platform's reader rule; the UI never parses rules.
final class LoginSpec {
  const LoginSpec({
    required this.sessionKey,
    required this.loginUrl,
    required this.allowedHosts,
    required this._isLoggedIn,
  });

  /// `Account.sessionKey`: the web data store of this account (local only).
  final String sessionKey;

  /// First page of the login web view.
  final Uri loginUrl;

  /// Hosts the rule allows: exact hosts or `*.example.com` wildcards.
  final List<String> allowedHosts;

  final bool Function(Uri url) _isLoggedIn;

  /// Whether [url] (a main-frame URL) means the user is logged in
  /// (`login.loggedInWhen` of the rule).
  bool isLoggedIn(Uri url) => _isLoggedIn(url);

  /// Whether [host] is covered by [allowedHosts].
  bool allowsHost(String host) {
    final h = host.toLowerCase();
    for (final entry in allowedHosts) {
      final e = entry.toLowerCase();
      if (e.startsWith('*.')) {
        if (h.endsWith(e.substring(1))) return true;
      } else if (h == e) {
        return true;
      }
    }
    return false;
  }

  @override
  String toString() => 'LoginSpec(${loginUrl.host})';
}
