/// Read-flow failures (docs/design/04 §4 ⑤). Cancelling is not a failure:
/// it returns to the previous step without a message.
enum ReadFailure {
  /// `refresh` threw or took longer than 30 s.
  timeout,

  /// The rule no longer matches the platform's pages.
  ruleError,

  /// Logged in, but no paid subscription (`ReadNoSubscription`).
  noSubscription,

  /// The read found no valid login.
  needsLogin,

  /// No reader rule for this platform.
  unsupported,

  /// `prepareLogin` failed (no rule, or the account vanished).
  loginUnavailable,
}

/// Title and explanation of [failure] for [platformName].
(String title, String message) readFailureText(
  ReadFailure failure,
  String platformName,
) => switch (failure) {
  ReadFailure.timeout => ('连接超时', '连接超时，请检查网络'),
  ReadFailure.ruleError => (
    '暂时无法自动读取',
    '$platformName 页面有变化，暂时无法自动读取。我们会更新读取规则。',
  ),
  ReadFailure.noSubscription => ('没有付费订阅', '这个账号目前没有付费订阅'),
  ReadFailure.needsLogin => ('登录没有完成', '没有检测到有效的登录，请重新登录'),
  ReadFailure.unsupported => ('暂不支持自动读取', '$platformName 暂不支持自动读取，可以手动填写'),
  ReadFailure.loginUnavailable => (
    '无法打开登录页',
    '暂时无法打开 $platformName 的登录页，请稍后重试或手动填写',
  ),
};
