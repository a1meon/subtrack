import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/local_date.dart';

part 'subscription_snapshot.freezed.dart';

/// What a reader (web rule or, later, email parser) extracted for an
/// account (§6). Null fields were not found and keep their current value.
@freezed
abstract class SubscriptionSnapshot with _$SubscriptionSnapshot {
  const factory SubscriptionSnapshot({
    String? planName,
    LocalDate? nextDueDate,
    bool? autoRenew,
    int? priceMinor,
    String? currency,
  }) = _SubscriptionSnapshot;
}
