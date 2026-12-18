import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/reminder_settings.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/money.dart';
import 'package:subtrack/reminders/reminder_planner.dart';

import '../support/factories.dart';

void main() {
  final now = DateTime(2026, 12, 17, 10);
  const settings = ReminderSettings();

  List<DateTime> fireTimes(
    List<Subscription> subs, {
    ReminderSettings s = settings,
    DateTime? at,
    int limit = maxScheduledNotifications,
  }) => [
    for (final r in planReminders(
      subscriptions: subs,
      settings: s,
      now: at ?? now,
      limit: limit,
    ))
      r.fireAt,
  ];

  test('empty list plans nothing', () {
    expect(
      planReminders(subscriptions: const [], settings: settings, now: now),
      isEmpty,
    );
  });

  test('3 days and 1 day before, at 09:00 local', () {
    final s = sub(nextDueDate: d('2026-12-25'), autoRenew: false);
    expect(fireTimes([s]), [
      DateTime(2026, 12, 22, 9),
      DateTime(2026, 12, 24, 9),
    ]);
  });

  test('reminders whose time has passed are dropped', () {
    // 3-day reminder was yesterday; 1-day reminder is tomorrow.
    expect(fireTimes([sub(nextDueDate: d('2026-12-19'), autoRenew: false)]), [
      DateTime(2026, 12, 18, 9),
    ]);
    // 1-day reminder was today at 09:00, now is 10:00.
    expect(
      fireTimes([sub(nextDueDate: d('2026-12-18'), autoRenew: false)]),
      isEmpty,
    );
    // Same, at 08:59 it is still ahead.
    expect(
      fireTimes([
        sub(nextDueDate: d('2026-12-18'), autoRenew: false),
      ], at: DateTime(2026, 12, 17, 8, 59)),
      [DateTime(2026, 12, 17, 9)],
    );
    // Exactly at fire time counts as passed.
    expect(
      fireTimes([
        sub(nextDueDate: d('2026-12-18'), autoRenew: false),
      ], at: DateTime(2026, 12, 17, 9)),
      isEmpty,
    );
    // Overdue without auto-renew: nothing.
    expect(
      fireTimes([sub(nextDueDate: d('2026-12-01'), autoRenew: false)]),
      isEmpty,
    );
  });

  test('now given as a UTC instant compares by instant', () {
    final s = sub(nextDueDate: d('2026-12-18'), autoRenew: false);
    final justBefore = DateTime(2026, 12, 17, 8, 59).toUtc();
    expect(fireTimes([s], at: justBefore), [DateTime(2026, 12, 17, 9)]);
  });

  test('paused is skipped by default, included when the switch is off', () {
    final paused = sub(
      nextDueDate: d('2026-12-25'),
      status: SubscriptionStatus.paused,
    );
    expect(fireTimes([paused]), isEmpty);
    expect(
      fireTimes([paused], s: const ReminderSettings(skipPaused: false)),
      hasLength(2),
    );
  });

  test(
    'auto-renew off, cancelled and expired with dates ahead are reminded',
    () {
      for (final s in [
        sub(nextDueDate: d('2026-12-25'), autoRenew: false),
        sub(nextDueDate: d('2026-12-25'), status: SubscriptionStatus.cancelled),
        sub(nextDueDate: d('2026-12-25'), status: SubscriptionStatus.expired),
      ]) {
        expect(fireTimes([s]), hasLength(2), reason: '$s');
      }
    },
  );

  test('deleted subscriptions are skipped', () {
    expect(
      fireTimes([
        sub(nextDueDate: d('2026-12-25'), deletedAt: DateTime.utc(2026)),
      ]),
      isEmpty,
    );
  });

  test('per-subscription offsets override settings; bad values ignored', () {
    expect(
      fireTimes([
        sub(
          nextDueDate: d('2026-12-25'),
          autoRenew: false,
          reminderOffsets: [0, 7, 0, -1],
        ),
      ]),
      [DateTime(2026, 12, 18, 9), DateTime(2026, 12, 25, 9)],
    );
    expect(
      fireTimes([sub(nextDueDate: d('2026-12-25'), reminderOffsets: const [])]),
      isEmpty,
    );
  });

  test('custom time of day', () {
    expect(
      fireTimes([
        sub(nextDueDate: d('2026-12-25'), autoRenew: false),
      ], s: const ReminderSettings(offsets: [1], hour: 20, minute: 30)),
      [DateTime(2026, 12, 24, 20, 30)],
    );
  });

  test('crosses the year boundary and leap day', () {
    expect(fireTimes([sub(nextDueDate: d('2027-01-01'), autoRenew: false)]), [
      DateTime(2026, 12, 29, 9),
      DateTime(2026, 12, 31, 9),
    ]);
    expect(
      fireTimes([
        sub(nextDueDate: d('2028-03-01'), autoRenew: false),
      ], at: DateTime(2028, 2, 1)),
      [DateTime(2028, 2, 27, 9), DateTime(2028, 2, 29, 9)],
    );
  });

  test('wall-clock time stays 09:00 across DST changes', () {
    final times = fireTimes([
      sub(nextDueDate: d('2027-03-15'), autoRenew: false),
    ], s: const ReminderSettings(offsets: [0]));
    expect(times.single.hour, 9);
    final times2 = fireTimes([
      sub(nextDueDate: d('2027-11-08'), autoRenew: false),
    ], s: const ReminderSettings(offsets: [0]));
    expect(times2.single.hour, 9);
  });

  test('auto-renewing subscriptions are planned for following periods', () {
    final s = sub(anchorDate: d('2027-01-31'), nextDueDate: d('2027-01-31'));
    final times = fireTimes([s], limit: 6);
    expect(times, [
      DateTime(2027, 1, 28, 9),
      DateTime(2027, 1, 30, 9),
      DateTime(2027, 2, 25, 9), // due 02-28
      DateTime(2027, 2, 27, 9),
      DateTime(2027, 3, 28, 9), // due 03-31
      DateTime(2027, 3, 30, 9),
    ]);
  });

  test('overdue auto-renew subscription is reminded for the next period', () {
    final s = sub(anchorDate: d('2026-11-10'), nextDueDate: d('2026-12-10'));
    expect(fireTimes([s], limit: 1), [DateTime(2027, 1, 7, 9)]);
  });

  test('yearly plans stay within the horizon; weekly fills the limit', () {
    final yearly = sub(
      cycle: BillingCycle.yearly,
      nextDueDate: d('2027-01-10'),
    );
    expect(fireTimes([yearly]), hasLength(4)); // 2027 and 2028 dates
    final weekly = sub(
      cycle: const BillingCycle(unit: CycleUnit.week),
      nextDueDate: d('2026-12-24'),
    );
    expect(fireTimes([weekly]), hasLength(maxScheduledNotifications));
  });

  test('same fireAt is merged with totals per currency', () {
    final due = d('2026-12-25');
    final plan = planReminders(
      subscriptions: [
        sub(id: 'b', nextDueDate: due, autoRenew: false, priceMinor: 2000),
        sub(id: 'a', nextDueDate: due, autoRenew: false, priceMinor: 4000),
        sub(
          id: 'c',
          nextDueDate: due,
          autoRenew: false,
          priceMinor: 3900,
          currency: 'CNY',
        ),
        sub(
          id: 'd',
          nextDueDate: due,
          autoRenew: false,
          priceMinor: null,
          currency: null,
        ),
      ],
      settings: const ReminderSettings(offsets: [1]),
      now: now,
    );
    final r = plan.single;
    expect(r.subscriptionIds, ['a', 'b', 'c', 'd']);
    expect(r.totals, const [
      Money(priceMinor: 3900, currency: 'CNY'),
      Money(priceMinor: 6000, currency: 'USD'),
    ]);
  });

  test(
    'merged totals exclude bundled subscriptions (zero or reference price)',
    () {
      final due = d('2026-12-25');
      for (final bundledPrice in [0, 19800]) {
        final plan = planReminders(
          subscriptions: [
            sub(
              id: 'bundled',
              nextDueDate: due,
              autoRenew: false,
              priceMinor: bundledPrice,
              currency: 'CNY',
              isBundled: true,
              bundledWith: '淘宝 88VIP',
            ),
            sub(
              id: 'paid',
              nextDueDate: due,
              autoRenew: false,
              priceMinor: 2000,
              currency: 'USD',
            ),
          ],
          settings: const ReminderSettings(offsets: [1]),
          now: now,
        );
        final r = plan.single;
        expect(r.subscriptionIds, ['bundled', 'paid']);
        expect(r.totals, const [
          Money(priceMinor: 2000, currency: 'USD'),
        ], reason: 'bundledPrice=$bundledPrice should not enter merged totals');
      }
    },
  );

  test(
    'merged notification of only bundled subscriptions leaves totals empty',
    () {
      final due = d('2026-12-25');
      final plan = planReminders(
        subscriptions: [
          sub(
            id: 'b1',
            nextDueDate: due,
            autoRenew: false,
            priceMinor: 0,
            currency: 'CNY',
            isBundled: true,
            bundledWith: '淘宝 88VIP',
          ),
          sub(
            id: 'b2',
            nextDueDate: due,
            autoRenew: false,
            priceMinor: 12800,
            currency: 'CNY',
            isBundled: true,
            bundledWith: '京东 PLUS',
          ),
        ],
        settings: const ReminderSettings(offsets: [1]),
        now: now,
      );
      final r = plan.single;
      expect(r.subscriptionIds, ['b1', 'b2']);
      expect(r.totals, isEmpty);
    },
  );

  test('notification ids are stable, positive 31-bit and distinct', () {
    final t = DateTime(2026, 12, 20, 9);
    final id = notificationIdFor(t, ['a', 'b']);
    expect(id, notificationIdFor(t, ['a', 'b']));
    expect(id, inInclusiveRange(0, 0x7fffffff));
    expect(id, isNot(notificationIdFor(t, ['a'])));
    expect(
      id,
      isNot(notificationIdFor(t.add(const Duration(days: 1)), ['a', 'b'])),
    );
  });

  group('limit of 60', () {
    List<Subscription> distinctDays(int n) => [
      for (var i = 0; i < n; i++)
        sub(
          id: 's$i',
          nextDueDate: d('2026-12-20').addDays(i),
          autoRenew: false,
          reminderOffsets: [1],
        ),
    ];

    test('exactly 60 are all planned', () {
      final plan = planReminders(
        subscriptions: distinctDays(60),
        settings: settings,
        now: now,
      );
      expect(plan, hasLength(60));
    });

    test('more than 60 keeps the earliest 60', () {
      final plan = planReminders(
        subscriptions: distinctDays(75).reversed.toList(),
        settings: settings,
        now: now,
      );
      expect(plan, hasLength(60));
      expect(plan.first.subscriptionIds, ['s0']);
      expect(plan.last.subscriptionIds, ['s59']);
      final sorted = [...plan]..sort((a, b) => a.fireAt.compareTo(b.fireAt));
      expect(plan, sorted);
    });

    test('merged notifications count once', () {
      final sameDay = [
        for (var i = 0; i < 100; i++)
          sub(id: 'x$i', nextDueDate: d('2026-12-25'), autoRenew: false),
      ];
      final plan = planReminders(
        subscriptions: sameDay,
        settings: settings,
        now: now,
      );
      expect(plan, hasLength(2));
      expect(plan.first.subscriptionIds, hasLength(100));
    });

    test('limit 0 plans nothing', () {
      expect(fireTimes(distinctDays(3), limit: 0), isEmpty);
    });
  });
}
