/// Outcome of the visible login web view (§6, §13).
enum LoginResult {
  /// `login.loggedInWhen` matched.
  loggedIn,

  /// The user closed the page before login was detected.
  cancelled,

  /// Login could not be detected (e.g. third-party OAuth was refused);
  /// the UI suggests email/password login or manual entry.
  failed,
}
