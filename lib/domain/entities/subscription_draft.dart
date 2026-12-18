import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/billing_cycle.dart';
import '../value_objects/local_date.dart';
import 'quota_unit.dart';
import 'subscription_status.dart';

part 'subscription_draft.freezed.dart';

/// Input of `SubscriptionRepository.upsert` from the edit form (§13).
///
/// [id] null creates a new subscription. [nextDueDate] null means "derive
/// from [anchorDate] and [cycle]" (domain `nextDue`). Fields the user
/// touched in the form are listed in [editedFields] and merged into
/// `Subscription.manualFields`.
@freezed
abstract class SubscriptionDraft with _$SubscriptionDraft {
  const factory SubscriptionDraft({
    String? id,
    required String accountId,
    @Default('') String planName,
    required int priceMinor,
    required String currency,
    required BillingCycle cycle,
    required LocalDate anchorDate,
    LocalDate? nextDueDate,
    @Default(true) bool autoRenew,
    @Default(SubscriptionStatus.active) SubscriptionStatus status,
    @Default(false) bool isBundled,
    String? bundledWith,
    @Default(false) bool noExpiry,
    QuotaUnit? quotaUnit,
    int? quotaUsed,
    int? quotaTotal,
    String? quotaCurrency,
    List<int>? reminderOffsets,
    String? note,
    @Default(<String>{}) Set<String> editedFields,
  }) = _SubscriptionDraft;
}
