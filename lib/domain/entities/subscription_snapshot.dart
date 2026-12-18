import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/local_date.dart';
import 'data_source.dart';
import 'quota_unit.dart';

part 'subscription_snapshot.freezed.dart';

/// What a reader (L1 direct adapter, L2 web rule, or later email parser)
/// extracted for an account (§3.3, §6). Null fields were not found and keep
/// their current value.
@freezed
abstract class SubscriptionSnapshot with _$SubscriptionSnapshot {
  const factory SubscriptionSnapshot({
    String? planName,
    LocalDate? nextDueDate,
    bool? autoRenew,
    int? priceMinor,
    String? currency,

    /// Optional originating [DataSource] (`webReader`, `subUrl`, `apiKey`).
    /// Defaults to [DataSource.webReader] when applied if null.
    DataSource? source,

    /// V2: true for permanent traffic packs (`expire=0`) or prepaid balances.
    bool? noExpiry,

    /// V2: quota 4-tuple extracted by VPN / V2Board / API balance readers.
    QuotaUnit? quotaUnit,
    int? quotaUsed,
    int? quotaTotal,
    String? quotaCurrency,
  }) = _SubscriptionSnapshot;
}
