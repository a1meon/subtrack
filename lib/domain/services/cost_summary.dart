import '../entities/subscription.dart';
import '../entities/subscription_status.dart';
import '../value_objects/billing_cycle.dart';
import '../value_objects/cycle_unit.dart';
import '../value_objects/money.dart';
import '../value_objects/monthly_total.dart';

/// Normalises [price] per [cycle] to a monthly amount in minor units
/// (docs/architecture.md §3.2):
///
/// - month: price / count
/// - year: price / (12 × count)
/// - week: price × 52 / (12 × count)
/// - day: price × 30.4375 / count
///
/// Computed with integers (no floating point) and rounded half up to the
/// nearest minor unit, e.g. ¥399.00 per year → ¥33.25 per month.
int monthlyCostMinor(Money price, BillingCycle cycle) {
  final count = cycle.count;
  if (count < 1) {
    throw ArgumentError.value(count, 'cycle.count', 'must be ≥ 1');
  }
  final p = price.priceMinor;
  final (numerator, denominator) = switch (cycle.unit) {
    CycleUnit.month => (p, count),
    CycleUnit.year => (p, 12 * count),
    CycleUnit.week => (p * 52, 12 * count),
    CycleUnit.day => (p * 304375, 10000 * count),
  };
  return _divideRoundHalfUp(numerator, denominator);
}

/// Yearly cost of [price] per [cycle], rounded once. Multiplying the rounded
/// monthly amount by 12 would turn 99.99 per year into 99.96.
int yearlyCostMinor(Money price, BillingCycle cycle) {
  final count = cycle.count;
  if (count < 1) {
    throw ArgumentError.value(count, 'cycle.count', 'must be ≥ 1');
  }
  final p = price.priceMinor;
  final (numerator, denominator) = switch (cycle.unit) {
    CycleUnit.month => (p * 12, count),
    CycleUnit.year => (p, count),
    CycleUnit.week => (p * 52, count),
    CycleUnit.day => (p * 36525, 100 * count),
  };
  return _divideRoundHalfUp(numerator, denominator);
}

/// Monthly cost of [subscription], or null when its price is unknown or when
/// it has no fixed billing expiry ([Subscription.noExpiry], e.g. prepaid API
/// balance or permanent traffic pack).
int? monthlyCostOf(Subscription subscription) {
  if (subscription.noExpiry) return null;
  final price = subscription.price;
  return price == null ? null : monthlyCostMinor(price, subscription.cycle);
}

/// Whether [subscription] counts towards "本月预计支出" (§3.2):
/// - not soft-deleted;
/// - status `active` (paused, cancelled and expired ones are not being paid);
/// - price is known;
/// - not a bundled/perk membership (`isBundled == false`);
/// - not a permanent / pay-as-you-go item (`noExpiry == false`).
bool countsTowardsMonthlyTotal(Subscription subscription) =>
    subscription.deletedAt == null &&
    subscription.status == SubscriptionStatus.active &&
    subscription.price != null &&
    !subscription.isBundled &&
    !subscription.noExpiry;

/// Sums monthly costs per currency, without FX conversion (§16.2).
///
/// Only subscriptions accepted by [countsTowardsMonthlyTotal] are included;
/// subscriptions with an unknown price are skipped. Each subscription is
/// rounded first and then summed, so a total always equals the sum of the
/// per-row amounts shown in the list.
///
/// Ordered by subscription count (descending), then currency code, so the
/// first entry is the "订阅最多的币种" shown large (docs/design/02 §1).
List<MonthlyTotal> summarizeMonthly(Iterable<Subscription> subscriptions) =>
    _summarize(subscriptions, monthlyCostMinor);

/// [summarizeMonthly] with [yearlyCostMinor] per subscription.
List<MonthlyTotal> summarizeYearly(Iterable<Subscription> subscriptions) =>
    _summarize(subscriptions, yearlyCostMinor);

List<MonthlyTotal> _summarize(
  Iterable<Subscription> subscriptions,
  int Function(Money price, BillingCycle cycle) cost,
) {
  final amounts = <String, int>{};
  final counts = <String, int>{};
  for (final s in subscriptions) {
    if (!countsTowardsMonthlyTotal(s)) continue;
    final price = s.price!;
    amounts[price.currency] =
        (amounts[price.currency] ?? 0) + cost(price, s.cycle);
    counts[price.currency] = (counts[price.currency] ?? 0) + 1;
  }
  final currencies = amounts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  return [
    for (final currency in currencies)
      MonthlyTotal(
        total: Money(priceMinor: amounts[currency]!, currency: currency),
        subscriptionCount: counts[currency]!,
      ),
  ];
}

int _divideRoundHalfUp(int numerator, int denominator) {
  if (numerator < 0) return -_divideRoundHalfUp(-numerator, denominator);
  return (2 * numerator + denominator) ~/ (2 * denominator);
}
