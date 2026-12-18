import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/billing_cycle.dart';
import '../value_objects/local_date.dart';
import '../value_objects/money.dart';
import 'data_source.dart';
import 'quota_unit.dart';
import 'subscription_status.dart';

part 'subscription.freezed.dart';

final RegExp _quotaIso4217 = RegExp(r'^[A-Z]{3}$');

/// A subscription on one account (docs/architecture.md §3.1).
///
/// [priceMinor] and [currency] are both set or both null (price unknown,
/// e.g. a reader could not get it); unknown prices are left out of the
/// monthly totals.
///
/// V2 adds bundle/perk metadata ([isBundled], [bundledWith]), permanent /
/// pay-as-you-go flag ([noExpiry]), and the integer quota 4-tuple
/// ([quotaUnit], [quotaUsed], [quotaTotal], [quotaCurrency]).
@freezed
abstract class Subscription with _$Subscription {
  @Assert(
    '(priceMinor == null) == (currency == null)',
    'priceMinor and currency must both be set or both be null',
  )
  @Assert('quotaUsed == null || quotaUsed >= 0', 'quotaUsed must be >= 0')
  @Assert('quotaTotal == null || quotaTotal >= 0', 'quotaTotal must be >= 0')
  @Assert(
    'quotaUnit != null || (quotaUsed == null && quotaTotal == null)',
    'quotaUsed and quotaTotal require quotaUnit to be set',
  )
  @Assert(
    '(quotaUnit == QuotaUnit.balanceMinor) == (quotaCurrency != null)',
    'quotaCurrency must be set if and only if quotaUnit is balanceMinor',
  )
  @Assert(
    'quotaCurrency == null || quotaCurrency.length == 3',
    'quotaCurrency must be a 3-letter ISO 4217 code',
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

    /// V2: true for perk/bundled memberships (e.g. 88VIP); excluded from
    /// monthly spend totals while keeping due-date reminders (§3.2).
    @Default(false) bool isBundled,

    /// V2: optional parent bundle name (max 100 chars, e.g. "88VIP").
    String? bundledWith,

    /// V2: true for plans with no fixed expiry date (e.g. VPN expire=0 or
    /// DeepSeek prepaid balance); excluded from due rollover/expiry (§3.2).
    @Default(false) bool noExpiry,

    /// V2: optional quota measurement unit (`bytes`, `balanceMinor`, `credits`).
    QuotaUnit? quotaUnit,

    /// V2: optional non-negative consumed quota in [quotaUnit].
    int? quotaUsed,

    /// V2: optional non-negative total/remaining quota capacity in [quotaUnit].
    int? quotaTotal,

    /// V2: 3-letter ISO 4217 currency; non-null iff [quotaUnit] == balanceMinor.
    String? quotaCurrency,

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

  /// Max length of [bundledWith] matching `subscriptions_bundled_with_chk`.
  static const int maxBundledWithLength = 100;

  /// Validates [bundledWith] length (null or <= 100 Unicode code points).
  static bool hasValidBundledWith(String? bundledWith) =>
      bundledWith == null || bundledWith.runes.length <= maxBundledWithLength;

  /// Validates the V2 quota 4-tuple invariants matching `0002` SQL:
  /// - `quotaUsed` and `quotaTotal` must be `>= 0` when present;
  /// - when `quotaUnit == null`, `quotaUsed`, `quotaTotal`, and `quotaCurrency`
  ///   must all be `null`;
  /// - `quotaCurrency != null` iff `quotaUnit == QuotaUnit.balanceMinor`, and
  ///   must match `^[A-Z]{3}$`.
  static bool hasValidQuota(
    QuotaUnit? quotaUnit,
    int? quotaUsed,
    int? quotaTotal,
    String? quotaCurrency,
  ) {
    if (quotaUsed != null && quotaUsed < 0) return false;
    if (quotaTotal != null && quotaTotal < 0) return false;
    if (quotaUnit == null) {
      return quotaUsed == null && quotaTotal == null && quotaCurrency == null;
    }
    if (quotaUnit == QuotaUnit.balanceMinor) {
      return quotaCurrency != null && _quotaIso4217.hasMatch(quotaCurrency);
    }
    return quotaCurrency == null;
  }
}
