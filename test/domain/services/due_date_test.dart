import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/services/due_date.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';

import '../../support/factories.dart';

const weekly = BillingCycle(unit: CycleUnit.week);
const daily = BillingCycle(unit: CycleUnit.day);

void main() {
  group('addCycles', () {
    test('month-end anchor clamps and re-aligns to the anchor day', () {
      final anchor = d('2027-01-31');
      expect(
        [
          for (var k = 0; k < 6; k++)
            addCycles(anchor, BillingCycle.monthly, k),
        ],
        [
          d('2027-01-31'),
          d('2027-02-28'),
          d('2027-03-31'),
          d('2027-04-30'),
          d('2027-05-31'),
          d('2027-06-30'),
        ],
      );
    });

    test('leap year February gets the 29th', () {
      expect(
        addCycles(d('2028-01-31'), BillingCycle.monthly, 1),
        d('2028-02-29'),
      );
      expect(
        addCycles(d('2028-01-30'), BillingCycle.monthly, 1),
        d('2028-02-29'),
      );
    });

    test('anchor on the 30th clamps only in February', () {
      final anchor = d('2027-01-30');
      expect(addCycles(anchor, BillingCycle.monthly, 1), d('2027-02-28'));
      expect(addCycles(anchor, BillingCycle.monthly, 2), d('2027-03-30'));
    });

    test('yearly from Feb 29 clamps to Feb 28 and returns on leap years', () {
      final anchor = d('2028-02-29');
      expect(addCycles(anchor, BillingCycle.yearly, 1), d('2029-02-28'));
      expect(addCycles(anchor, BillingCycle.yearly, 3), d('2031-02-28'));
      expect(addCycles(anchor, BillingCycle.yearly, 4), d('2032-02-29'));
    });

    test('crosses the year boundary', () {
      expect(
        addCycles(d('2026-12-31'), BillingCycle.monthly, 1),
        d('2027-01-31'),
      );
      expect(
        addCycles(d('2026-11-30'), BillingCycle.quarterly, 1),
        d('2027-02-28'),
      );
      expect(addCycles(d('2026-12-28'), weekly, 1), d('2027-01-04'));
    });

    test('custom counts: every 2 weeks, every 10 days, every 6 months', () {
      final anchor = d('2027-01-01');
      expect(
        addCycles(
          anchor,
          const BillingCycle(unit: CycleUnit.week, count: 2),
          3,
        ),
        d('2027-02-12'),
      );
      expect(
        addCycles(
          anchor,
          const BillingCycle(unit: CycleUnit.day, count: 10),
          4,
        ),
        d('2027-02-10'),
      );
      expect(
        addCycles(
          d('2027-08-31'),
          const BillingCycle(unit: CycleUnit.month, count: 6),
          1,
        ),
        d('2028-02-29'),
      );
    });

    test('negative k is rejected', () {
      expect(
        () => addCycles(d('2027-01-01'), BillingCycle.monthly, -1),
        throwsRangeError,
      );
    });
  });

  group('nextDue', () {
    test('anchor today or in the future is returned unchanged', () {
      expect(
        nextDue(d('2027-01-10'), BillingCycle.monthly, d('2027-01-10')),
        d('2027-01-10'),
      );
      expect(
        nextDue(d('2027-03-01'), BillingCycle.monthly, d('2027-01-10')),
        d('2027-03-01'),
      );
    });

    test('a due date equal to today counts (first date ≥ today)', () {
      expect(
        nextDue(d('2026-11-17'), BillingCycle.monthly, d('2026-12-17')),
        d('2026-12-17'),
      );
    });

    test('monthly month-end anchor', () {
      final anchor = d('2027-01-31');
      expect(
        nextDue(anchor, BillingCycle.monthly, d('2027-02-01')),
        d('2027-02-28'),
      );
      expect(
        nextDue(anchor, BillingCycle.monthly, d('2027-03-01')),
        d('2027-03-31'),
      );
      expect(
        nextDue(anchor, BillingCycle.monthly, d('2027-03-31')),
        d('2027-03-31'),
      );
      expect(
        nextDue(anchor, BillingCycle.monthly, d('2027-04-01')),
        d('2027-04-30'),
      );
      expect(
        nextDue(anchor, BillingCycle.monthly, d('2028-02-15')),
        d('2028-02-29'),
      );
    });

    test('monthly anchor on the 31st across many years stays aligned', () {
      expect(
        nextDue(d('2020-01-31'), BillingCycle.monthly, d('2031-07-01')),
        d('2031-07-31'),
      );
    });

    test('yearly anchor Feb 29', () {
      final anchor = d('2024-02-29');
      expect(
        nextDue(anchor, BillingCycle.yearly, d('2026-12-17')),
        d('2027-02-28'),
      );
      expect(
        nextDue(anchor, BillingCycle.yearly, d('2027-03-01')),
        d('2028-02-29'),
      );
    });

    test('yearly across the year boundary', () {
      expect(
        nextDue(d('2025-12-20'), BillingCycle.yearly, d('2026-12-21')),
        d('2027-12-20'),
      );
      expect(
        nextDue(d('2025-12-20'), BillingCycle.yearly, d('2026-12-17')),
        d('2026-12-20'),
      );
    });

    test('weekly and daily', () {
      // 2026-12-17 is a Thursday.
      expect(
        nextDue(d('2026-12-03'), weekly, d('2026-12-17')),
        d('2026-12-17'),
      );
      expect(
        nextDue(d('2026-12-03'), weekly, d('2026-12-18')),
        d('2026-12-24'),
      );
      expect(
        nextDue(d('2026-12-28'), weekly, d('2027-01-02')),
        d('2027-01-04'),
      );
      expect(nextDue(d('2026-12-01'), daily, d('2026-12-17')), d('2026-12-17'));
      expect(
        nextDue(
          d('2026-12-01'),
          const BillingCycle(unit: CycleUnit.day, count: 30),
          d('2026-12-17'),
        ),
        d('2026-12-31'),
      );
    });

    test('quarterly from Nov 30', () {
      expect(
        nextDue(d('2026-11-30'), BillingCycle.quarterly, d('2026-12-17')),
        d('2027-02-28'),
      );
      expect(
        nextDue(d('2026-11-30'), BillingCycle.quarterly, d('2027-03-01')),
        d('2027-05-30'),
      );
    });

    test('result is always on the grid and is the first one ≥ today', () {
      const cycles = [
        BillingCycle.monthly,
        BillingCycle.quarterly,
        BillingCycle.yearly,
        weekly,
        daily,
        BillingCycle(unit: CycleUnit.month, count: 7),
      ];
      final anchors = [d('2024-01-31'), d('2024-02-29'), d('2025-08-30')];
      for (final cycle in cycles) {
        for (final anchor in anchors) {
          for (var offset = 0; offset < 800; offset += 13) {
            final today = d('2025-01-01').addDays(offset);
            final due = nextDue(anchor, cycle, today);
            expect(due.isBefore(today), isFalse);
            final grid = [
              for (var k = 0; k < 2000; k++) addCycles(anchor, cycle, k),
            ];
            final firstOnOrAfter = grid.firstWhere((g) => !g.isBefore(today));
            expect(due, firstOnOrAfter, reason: '$anchor $cycle $today');
          }
        }
      }
    });
  });

  group('advanceOnePeriod', () {
    test('on-grid due date follows the anchor (month-end)', () {
      final anchor = d('2027-01-31');
      expect(
        advanceOnePeriod(anchor, BillingCycle.monthly, d('2027-01-31')),
        d('2027-02-28'),
      );
      expect(
        advanceOnePeriod(anchor, BillingCycle.monthly, d('2027-02-28')),
        d('2027-03-31'),
      );
      expect(
        advanceOnePeriod(anchor, BillingCycle.monthly, d('2027-12-31')),
        d('2028-01-31'),
      );
    });

    test('off-grid due date (edited by hand) steps from itself', () {
      expect(
        advanceOnePeriod(
          d('2027-01-31'),
          BillingCycle.monthly,
          d('2027-02-15'),
        ),
        d('2027-03-15'),
      );
      expect(
        advanceOnePeriod(d('2027-01-10'), weekly, d('2027-01-12')),
        d('2027-01-19'),
      );
    });

    test('due before the anchor steps from the due date', () {
      expect(
        advanceOnePeriod(d('2027-05-01'), BillingCycle.yearly, d('2027-01-01')),
        d('2028-01-01'),
      );
    });

    test('yearly and weekly', () {
      expect(
        advanceOnePeriod(d('2024-02-29'), BillingCycle.yearly, d('2027-02-28')),
        d('2028-02-29'),
      );
      expect(
        advanceOnePeriod(d('2026-12-28'), weekly, d('2026-12-28')),
        d('2027-01-04'),
      );
    });

    test('followingDueDates previews the next periods', () {
      expect(
        followingDueDates(
          d('2027-01-31'),
          BillingCycle.monthly,
          d('2027-01-31'),
        ),
        [d('2027-02-28'), d('2027-03-31')],
      );
      expect(
        followingDueDates(
          d('2027-01-17'),
          BillingCycle.monthly,
          d('2027-01-17'),
          count: 3,
        ),
        [d('2027-02-17'), d('2027-03-17'), d('2027-04-17')],
      );
    });
  });

  group('daysLeft', () {
    test('calendar days, negative when overdue, across years', () {
      expect(daysLeft(d('2026-12-17'), d('2026-12-17')), 0);
      expect(daysLeft(d('2026-12-18'), d('2026-12-17')), 1);
      expect(daysLeft(d('2026-12-15'), d('2026-12-17')), -2);
      expect(daysLeft(d('2027-01-01'), d('2026-12-31')), 1);
      expect(daysLeft(d('2028-03-01'), d('2028-02-28')), 2);
    });
  });

  group('rollOver', () {
    final today = d('2026-12-17');

    test('auto-renew moves an overdue due date to the first one ≥ today', () {
      final s = sub(anchorDate: d('2026-08-31'), nextDueDate: d('2026-09-30'));
      final rolled = rollOver(s, today);
      expect(rolled.nextDueDate, d('2026-12-31'));
      expect(rolled.status, SubscriptionStatus.active);
    });

    test('auto-renew month-end anchor lands on clamped February', () {
      final s = sub(anchorDate: d('2027-01-31'), nextDueDate: d('2027-01-31'));
      expect(rollOver(s, d('2027-02-01')).nextDueDate, d('2027-02-28'));
    });

    test('off-grid due date keeps its own day', () {
      final s = sub(anchorDate: d('2026-01-31'), nextDueDate: d('2026-11-15'));
      expect(rollOver(s, today).nextDueDate, d('2027-01-15'));
    });

    test('auto-renew off marks expired and keeps the date', () {
      final s = sub(nextDueDate: d('2026-12-16'), autoRenew: false);
      final rolled = rollOver(s, today);
      expect(rolled.status, SubscriptionStatus.expired);
      expect(rolled.nextDueDate, d('2026-12-16'));
    });

    test('due today or later, paused, cancelled or deleted: unchanged', () {
      for (final s in [
        sub(nextDueDate: today),
        sub(nextDueDate: d('2026-12-01'), status: SubscriptionStatus.paused),
        sub(nextDueDate: d('2026-12-01'), status: SubscriptionStatus.cancelled),
        sub(nextDueDate: d('2026-12-01'), status: SubscriptionStatus.expired),
        sub(nextDueDate: d('2026-12-01'), deletedAt: DateTime.utc(2026)),
      ]) {
        expect(identical(rollOver(s, today), s), isTrue);
      }
    });
  });

  test('daysInMonth', () {
    expect(daysInMonth(2028, 2), 29);
    expect(daysInMonth(2027, 2), 28);
    expect(daysInMonth(2100, 2), 28);
    expect(daysInMonth(2000, 2), 29);
    expect(daysInMonth(2027, 4), 30);
    expect(daysInMonth(2027, 12), 31);
  });
}
