import '../entities/subscription.dart';
import '../value_objects/billing_cycle.dart';
import '../value_objects/money.dart';
import '../value_objects/monthly_total.dart';

/// Normalises [price] per [cycle] to a monthly amount in minor units:
/// `price × 30.4375 / cycleDays` (year = price / 12, week = price × 52 / 12),
/// docs/architecture.md §3.2.
int monthlyCostMinor(Money price, BillingCycle cycle) {
  // TODO(A1): implement rounding rules + unit tests.
  throw UnimplementedError('monthlyCostMinor (task A1)');
}

/// Sums monthly costs per currency, without FX conversion (§16.2).
/// Subscriptions with an unknown price (`price == null`) are skipped.
List<MonthlyTotal> summarizeMonthly(Iterable<Subscription> subscriptions) {
  // TODO(A1): skip unknown prices, deleted/paused; group by currency.
  throw UnimplementedError('summarizeMonthly (task A1)');
}
