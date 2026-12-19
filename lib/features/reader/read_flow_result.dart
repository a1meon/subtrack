/// How the read flow ended.
enum ReadFlowExit {
  /// Closed or cancelled; nothing kept.
  closed,

  /// Read values saved.
  saved,

  /// Saved, then the user wants to edit (「修改后保存」).
  editAfter,

  /// 「手动填写」 from a failure or the login page.
  manual,

  /// 「仍保存账号」: no subscription, keep the account.
  keptAccount,
}

/// Popped by `ReadFlowPage`.
class ReadFlowResult {
  const ReadFlowResult(
    this.exit, {
    this.accountId,
    this.subscriptionId,
    this.suggestedLabel,
  });

  final ReadFlowExit exit;

  /// The connected account (also when created by the flow).
  final String? accountId;

  /// The account's subscription after「修改后保存」, if any.
  final String? subscriptionId;
  final String? suggestedLabel;
}
