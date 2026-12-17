import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/billing_cycle.dart';
import '../value_objects/local_date.dart';
import '../value_objects/money.dart';
import 'data_source.dart';
import 'subscription_status.dart';

part 'subscription.freezed.dart';

/// A subscription on one account (docs/architecture.md §3.1).
///
/// [priceMinor] and [currency] are both set or both null (price unknown,
/// e.g. a reader could not get it); unknown prices are left out of the
/// monthly totals.
@freezed
abstract class Subscription with _$Subscription {
  @Assert(
    '(priceMinor == null) == (currency == null)',
    'priceMinor and currency must both be set or both be null',
  )
  const factory Subscription({
    /// uuid v4.
    required String id,

    /// null while signed out; backfilled with the current user on first
    /// Supabase sign-in, before upload (§3.1).
    String? userId,
    required String accountId,

    /// Plan name, e.g. "Plus".
    required String planName,

    /// Price in the currency's minor unit; null = unknown.
    int? priceMinor,

    /// ISO 4217; null exactly when [priceMinor] is null.
    String? currency,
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

    /// Last local modification (set even when offline).
    required DateTime localUpdatedAt,

    /// Server `updated_at`; null until first synced. Sync cursors and
    /// conflict resolution use only this (§5).
    DateTime? serverUpdatedAt,

    /// Soft delete.
    DateTime? deletedAt,
  }) = _Subscription;

  const Subscription._();

  /// [priceMinor] and [currency] as a value object; null when unknown.
  Money? get price {
    final minor = priceMinor;
    final code = currency;
    return minor == null || code == null
        ? null
        : Money(priceMinor: minor, currency: code);
  }

  /// Whether [priceMinor] and [currency] are both set or both null.
  static bool hasConsistentPrice(int? priceMinor, String? currency) =>
      (priceMinor == null) == (currency == null);
}
