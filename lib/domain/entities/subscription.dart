import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/billing_cycle.dart';
import '../value_objects/local_date.dart';
import '../value_objects/money.dart';
import 'data_source.dart';
import 'subscription_status.dart';

part 'subscription.freezed.dart';

/// A subscription on one account (docs/architecture.md §3.1).
///
/// Dates are [LocalDate] per §12 (the §3.1 sketch shows `DateTime`).
@freezed
abstract class Subscription with _$Subscription {
  const factory Subscription({
    /// uuid v4.
    required String id,
    required String userId,
    required String accountId,

    /// Plan name, e.g. "Plus".
    required String planName,

    /// Price in the currency's minor unit.
    required int priceMinor,

    /// ISO 4217.
    required String currency,
    required BillingCycle cycle,

    /// Billing anchor (first charge date).
    required LocalDate anchorDate,

    /// Next due date (calendar date only).
    required LocalDate nextDueDate,
    @Default(true) bool autoRenew,
    @Default(SubscriptionStatus.active) SubscriptionStatus status,
    @Default(DataSource.manual) DataSource source,

    /// Fields edited by the user (planName / priceMinor / nextDueDate …);
    /// reader results never overwrite them silently.
    @Default(<String>{}) Set<String> manualFields,

    /// null = use device-wide settings; e.g. `[3, 1, 0]` (0 = due day).
    List<int>? reminderOffsets,
    String? note,

    /// Server time; used by sync.
    required DateTime updatedAt,

    /// Soft delete.
    DateTime? deletedAt,
  }) = _Subscription;

  const Subscription._();

  /// [priceMinor] and [currency] as a value object.
  Money get price => Money(priceMinor: priceMinor, currency: currency);
}
