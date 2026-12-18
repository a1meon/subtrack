import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/entities/subscription_view.dart';
import 'package:subtrack/domain/value_objects/alert_level.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

final fixtureToday = LocalDate(2026, 12, 17);

Platform platform(String id) => Platform(
  id: id,
  name: id.toUpperCase(),
  monogram: id[0].toUpperCase(),
  colorLight: '#10A37F',
  colorDark: '#0E8F70',
);

/// A view due in [days] with a monthly price (null = unknown).
SubscriptionView view(
  String id, {
  required int days,
  String platformId = 'p',
  String accountId = 'a',
  int? price = 2000,
  String? currency = 'USD',
  int? monthly,
  SubscriptionStatus status = SubscriptionStatus.active,
  AlertLevel? level,
  BillingCycle cycle = BillingCycle.monthly,
  bool noExpiry = false,
  bool isBundled = false,
}) {
  final due = fixtureToday.addDays(days);
  final sub = Subscription(
    id: id,
    accountId: accountId,
    planName: 'Plan',
    priceMinor: price,
    currency: price == null ? null : currency,
    cycle: cycle,
    anchorDate: due,
    nextDueDate: due,
    status: status,
    noExpiry: noExpiry,
    isBundled: isBundled,
    localUpdatedAt: DateTime(2026, 12, 1),
  );
  return SubscriptionView(
    subscription: sub,
    platform: platform(platformId),
    account: Account(
      id: accountId,
      platformId: platformId,
      label: accountId,
      sessionKey: 's',
      localUpdatedAt: DateTime(2026, 12, 1),
    ),
    daysLeft: days,
    alertLevel:
        level ??
        (status == SubscriptionStatus.paused
            ? AlertLevel.muted
            : days <= 3
            ? AlertLevel.danger
            : days <= 7
            ? AlertLevel.warning
            : AlertLevel.ok),
    monthlyCostMinor: price == null ? null : (monthly ?? price),
  );
}
