import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/services/cost_summary.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/money.dart';
import 'package:subtrack/domain/value_objects/monthly_total.dart';

import '../../support/factories.dart';

Money usd(int minor) => Money(priceMinor: minor, currency: 'USD');

void main() {
  group('monthlyCostMinor', () {
    test('monthly is the price itself', () {
      expect(monthlyCostMinor(usd(2000), BillingCycle.monthly), 2000);
    });

    test('yearly is price / 12, rounded half up', () {
      expect(monthlyCostMinor(usd(39900), BillingCycle.yearly), 3325);
      expect(monthlyCostMinor(usd(12000), BillingCycle.yearly), 1000);
      // 100 / 12 = 8.33 → 8; 102 / 12 = 8.5 → 9.
      expect(monthlyCostMinor(usd(100), BillingCycle.yearly), 8);
      expect(monthlyCostMinor(usd(102), BillingCycle.yearly), 9);
    });

    test('weekly is price × 52 / 12', () {
      expect(
        monthlyCostMinor(usd(1200), const BillingCycle(unit: CycleUnit.week)),
        5200,
      );
      // 999 × 52 / 12 = 4329
      expect(
        monthlyCostMinor(usd(999), const BillingCycle(unit: CycleUnit.week)),
        4329,
      );
    });

    test('daily is price × 30.4375', () {
      expect(
        monthlyCostMinor(usd(100), const BillingCycle(unit: CycleUnit.day)),
        3044,
      );
      // every 30 days: 3000 × 30.4375 / 30 = 3043.75 → 3044
      expect(
        monthlyCostMinor(
          usd(3000),
          const BillingCycle(unit: CycleUnit.day, count: 30),
        ),
        3044,
      );
    });

    test('quarterly and multi-year counts', () {
      expect(monthlyCostMinor(usd(6000), BillingCycle.quarterly), 2000);
      expect(
        monthlyCostMinor(
          usd(24000),
          const BillingCycle(unit: CycleUnit.year, count: 2),
        ),
        1000,
      );
    });

    test('zero price and large amounts stay exact', () {
      expect(monthlyCostMinor(usd(0), BillingCycle.yearly), 0);
      expect(
        monthlyCostMinor(usd(999999999999), BillingCycle.monthly),
        999999999999,
      );
    });

    test('count < 1 is rejected', () {
      expect(
        () => monthlyCostMinor(
          usd(100),
          const BillingCycle(unit: CycleUnit.month, count: 0),
        ),
        throwsArgumentError,
      );
    });
  });

  group('monthlyCostOf', () {
    test('null when the price is unknown', () {
      expect(monthlyCostOf(sub(priceMinor: null, currency: null)), isNull);
      expect(
        monthlyCostOf(sub(cycle: BillingCycle.yearly, priceMinor: 1200)),
        100,
      );
    });
  });

  group('summarizeMonthly', () {
    test('empty list gives no totals', () {
      expect(summarizeMonthly(const []), isEmpty);
    });

    test('groups by currency without conversion, most-used currency first', () {
      final totals = summarizeMonthly([
        sub(id: 'a', priceMinor: 2000, currency: 'USD'),
        sub(
          id: 'b',
          priceMinor: 39900,
          currency: 'CNY',
          cycle: BillingCycle.yearly,
        ),
        sub(id: 'c', priceMinor: 2000, currency: 'USD'),
        sub(id: 'd', priceMinor: 6800, currency: 'CNY'),
        sub(id: 'e', priceMinor: 1500, currency: 'CNY'),
      ]);
      expect(totals, [
        const MonthlyTotal(
          total: Money(priceMinor: 3325 + 6800 + 1500, currency: 'CNY'),
          subscriptionCount: 3,
        ),
        const MonthlyTotal(
          total: Money(priceMinor: 4000, currency: 'USD'),
          subscriptionCount: 2,
        ),
      ]);
    });

    test('ties are ordered by currency code', () {
      final totals = summarizeMonthly([
        sub(id: 'a', currency: 'USD'),
        sub(id: 'b', currency: 'CNY'),
        sub(id: 'c', currency: 'EUR'),
      ]);
      expect(totals.map((t) => t.total.currency), ['CNY', 'EUR', 'USD']);
    });

    test('sums per-row rounded amounts', () {
      // 100 / 12 = 8.33 → 8 each; the total is 16, not round(16.67) = 17.
      final totals = summarizeMonthly([
        sub(id: 'a', priceMinor: 100, cycle: BillingCycle.yearly),
        sub(id: 'b', priceMinor: 100, cycle: BillingCycle.yearly),
      ]);
      expect(totals.single.total.priceMinor, 16);
    });

    test('skips unknown prices, deleted, paused, cancelled and expired', () {
      final totals = summarizeMonthly([
        sub(id: 'counted', priceMinor: 1000),
        sub(id: 'unknown', priceMinor: null, currency: null),
        sub(id: 'deleted', deletedAt: DateTime.utc(2026, 12)),
        sub(id: 'paused', status: SubscriptionStatus.paused),
        sub(id: 'cancelled', status: SubscriptionStatus.cancelled),
        sub(id: 'expired', status: SubscriptionStatus.expired),
        // Auto-renew off but still active: still paid this period.
        sub(id: 'no-renew', priceMinor: 500, autoRenew: false),
      ]);
      expect(totals, [
        const MonthlyTotal(
          total: Money(priceMinor: 1500, currency: 'USD'),
          subscriptionCount: 2,
        ),
      ]);
    });

    test('only unknown prices gives no totals', () {
      expect(
        summarizeMonthly([sub(priceMinor: null, currency: null)]),
        isEmpty,
      );
    });
  });
}
