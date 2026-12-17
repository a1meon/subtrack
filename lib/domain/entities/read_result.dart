import 'package:freezed_annotation/freezed_annotation.dart';

import 'subscription_snapshot.dart';

part 'read_result.freezed.dart';

/// Outcome of `ReaderAdapter.read` / `ReaderService.refresh` (§6).
@freezed
sealed class ReadResult with _$ReadResult {
  const factory ReadResult.ok(SubscriptionSnapshot snapshot) = ReadOk;
  const factory ReadResult.needsLogin() = ReadNeedsLogin;

  /// [message] is already redacted.
  const factory ReadResult.ruleError({
    required String stepId,
    required String message,
  }) = ReadRuleError;
  const factory ReadResult.unsupported() = ReadUnsupported;

  /// Logged in, but the account has no paid subscription right now (the
  /// rule's `output.noSubscriptionWhen` matched).
  const factory ReadResult.noSubscription() = ReadNoSubscription;
}
