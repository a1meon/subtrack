import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/services/cost_summary.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/money.dart';

void main() {
  test('yearly cost is not the rounded monthly cost times 12', () {
    const price = Money(priceMinor: 9999, currency: 'USD');
    expect(yearlyCostMinor(price, BillingCycle.yearly), 9999);
    expect(yearlyCostMinor(price, BillingCycle.monthly), 119988);
    expect(yearlyCostMinor(price, BillingCycle.quarterly), 39996);
    expect(
      yearlyCostMinor(price, const BillingCycle(unit: CycleUnit.week)),
      519948,
    );
    expect(
      yearlyCostMinor(
        const Money(priceMinor: 100, currency: 'USD'),
        const BillingCycle(unit: CycleUnit.day),
      ),
      36525,
    );
  });
}
