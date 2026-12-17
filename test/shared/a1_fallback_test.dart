// Tests the TEMPORARY A1 stand-ins; delete with lib/shared/a1_fallback.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/shared/a1_fallback.dart';

void main() {
  test('month-end clamping: 01-31 → 02-28 → 03-31', () {
    final anchor = LocalDate(2027, 1, 31);
    expect(
      fallbackStep(anchor, BillingCycle.monthly, 1),
      LocalDate(2027, 2, 28),
    );
    expect(
      fallbackStep(anchor, BillingCycle.monthly, 2),
      LocalDate(2027, 3, 31),
    );
    expect(
      fallbackStep(LocalDate(2028, 1, 31), BillingCycle.monthly, 1),
      LocalDate(2028, 2, 29),
    );
  });

  test('yearly from a leap day clamps to 02-28', () {
    expect(
      fallbackStep(LocalDate(2028, 2, 29), BillingCycle.yearly, 1),
      LocalDate(2029, 2, 28),
    );
  });

  test('nextDue picks the first date ≥ today', () {
    final today = LocalDate(2026, 12, 17);
    expect(
      uiNextDue(LocalDate(2026, 9, 18), BillingCycle.monthly, today),
      LocalDate(2026, 12, 18),
    );
    expect(
      uiNextDue(LocalDate(2026, 9, 17), BillingCycle.monthly, today),
      today,
    );
    expect(
      uiNextDue(LocalDate(2027, 2, 1), BillingCycle.monthly, today),
      LocalDate(2027, 2, 1),
    );
    expect(
      uiNextDue(
        LocalDate(2026, 12, 1),
        const BillingCycle(unit: CycleUnit.week, count: 2),
        today,
      ),
      LocalDate(2026, 12, 29),
    );
  });

  test('advance one period keeps the anchor day', () {
    final anchor = LocalDate(2027, 1, 31);
    expect(
      uiAdvanceOnePeriod(anchor, BillingCycle.monthly, LocalDate(2027, 2, 28)),
      LocalDate(2027, 3, 31),
    );
    expect(
      uiAdvanceOnePeriod(
        LocalDate(2026, 12, 17),
        BillingCycle.yearly,
        LocalDate(2026, 12, 17),
      ),
      LocalDate(2027, 12, 17),
    );
  });
}
