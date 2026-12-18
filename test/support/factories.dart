import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

/// Shorthand for `LocalDate.parse`.
LocalDate d(String iso) => LocalDate.parse(iso);

/// A subscription with sensible defaults for tests.
Subscription sub({
  String id = 'sub-1',
  String accountId = 'acc-1',
  String planName = 'Plus',
  int? priceMinor = 2000,
  String? currency = 'USD',
  BillingCycle cycle = BillingCycle.monthly,
  LocalDate? anchorDate,
  LocalDate? nextDueDate,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
  bool isBundled = false,
  String? bundledWith,
  List<int>? reminderOffsets,
  DateTime? deletedAt,
}) {
  final due = nextDueDate ?? anchorDate ?? LocalDate(2027, 1, 15);
  return Subscription(
    id: id,
    accountId: accountId,
    planName: planName,
    priceMinor: priceMinor,
    currency: currency,
    cycle: cycle,
    anchorDate: anchorDate ?? due,
    nextDueDate: due,
    autoRenew: autoRenew,
    status: status,
    isBundled: isBundled,
    bundledWith: bundledWith,
    reminderOffsets: reminderOffsets,
    localUpdatedAt: DateTime.utc(2026, 12, 1),
    deletedAt: deletedAt,
  );
}
