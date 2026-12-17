import '../entities/subscription_draft.dart';

/// Validates a [SubscriptionDraft] before it is saved (§13: "draft 校验在
/// domain"). Returns human-readable problems; empty means valid.
List<String> validateDraft(SubscriptionDraft draft) {
  // TODO(A1): price ≥ 0, ISO 4217 currency, cycle count 1–120, etc.
  throw UnimplementedError('validateDraft (task A1)');
}
