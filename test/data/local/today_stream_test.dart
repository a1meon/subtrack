import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/drift_subscription_repository.dart';
import 'package:subtrack/data/local/today_stream.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reminders/device_clock.dart';
import 'package:subtrack/reminders/device_time_zone.dart';

import 'local_test_env.dart';

void main() {
  test(
    'first completes immediately (cancel does not wait for midnight)',
    () async {
      final today = await watchToday(FixedClock(DateTime(2026, 12, 17, 10)))
          .first
          .timeout(const Duration(seconds: 1));
      expect(today, LocalDate(2026, 12, 17));
    },
  );

  test('emits again after local midnight', () async {
    final clock = TestClock(DateTime(2026, 12, 31, 23, 59, 59, 900));
    final seen = <LocalDate>[];
    final sub = watchToday(clock).listen(seen.add);
    await pumpEventQueue();
    clock.current = DateTime(2027, 1, 1, 0, 0, 1);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    await sub.cancel();
    expect(seen, [LocalDate(2026, 12, 31), LocalDate(2027, 1, 1)]);
  });

  test('watchHome().first works with the default today stream', () async {
    final env = LocalTestEnv();
    addTearDown(env.dispose);
    final repo = DriftSubscriptionRepository(
      db: env.db,
      platforms: env.platforms,
      clock: env.clock,
    );
    expect(
      await repo.watchHome().first.timeout(const Duration(seconds: 2)),
      isEmpty,
    );
  });

  test(
    'watchToday uses DeviceTimeZone and emits when zone crosses date',
    () async {
      // 2026-12-17 22:00 UTC is 2026-12-17 12:00 in Honolulu (UTC-10)
      // and 2026-12-18 07:00 in Tokyo (UTC+9).
      var zoneId = 'Pacific/Honolulu';
      final zone = DeviceTimeZone(readIdentifier: () async => zoneId);
      addTearDown(zone.dispose);
      await zone.refresh();

      final clock = FixedClock(DateTime.utc(2026, 12, 17, 22));
      expect(
        await watchToday(
          clock,
          timeZone: zone,
        ).first.timeout(const Duration(seconds: 1)),
        LocalDate(2026, 12, 17),
      );

      final seen = <LocalDate>[];
      final sub = watchToday(clock, timeZone: zone).listen(seen.add);
      await pumpEventQueue();
      expect(seen, [LocalDate(2026, 12, 17)]);

      zoneId = 'Asia/Tokyo';
      await zone.refresh();
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [LocalDate(2026, 12, 17), LocalDate(2026, 12, 18)]);
    },
  );

  test('DeviceClock.today follows DeviceTimeZone', () async {
    var zoneId = 'Pacific/Honolulu';
    final zone = DeviceTimeZone(readIdentifier: () async => zoneId);
    addTearDown(zone.dispose);
    await zone.refresh();

    final clock = DeviceClock(zone, now: () => DateTime.utc(2026, 12, 17, 22));
    expect(clock.today(), LocalDate(2026, 12, 17));

    zoneId = 'Asia/Tokyo';
    await zone.refresh();
    expect(clock.today(), LocalDate(2026, 12, 18));
  });

  test('rollOverdue and watchHome compute today in DeviceTimeZone', () async {
    var zoneId = 'Pacific/Honolulu';
    final zone = DeviceTimeZone(readIdentifier: () async => zoneId);
    addTearDown(zone.dispose);
    await zone.refresh();

    // 2026-12-17 22:00 UTC: Dec 17 in Honolulu, Dec 18 in Tokyo.
    final env = LocalTestEnv(now: DateTime.utc(2026, 12, 17, 22));
    addTearDown(env.dispose);
    final repo = DriftSubscriptionRepository(
      db: env.db,
      platforms: env.platforms,
      clock: DeviceClock(zone, now: env.clock.now),
      timeZone: zone,
    );

    final account = await env.accounts.create(
      platformId: 'chatgpt',
      label: 'work',
    );
    final created = await repo.upsert(
      SubscriptionDraft(
        accountId: account.id,
        planName: 'Plus',
        priceMinor: 2000,
        currency: 'USD',
        cycle: BillingCycle.monthly,
        anchorDate: LocalDate(2026, 11, 17),
        nextDueDate: LocalDate(2026, 12, 17),
      ),
    );

    // In Honolulu it is still Dec 17: 0 days left, not overdue.
    final honoluluView = (await repo.watchHome().first).single;
    expect(honoluluView.daysLeft, 0);
    expect(await repo.rollOverdue(), 0);

    // Switching to Tokyo moves "today" to Dec 18: -1 days left, then rolls!
    zoneId = 'Asia/Tokyo';
    await zone.refresh();
    final tokyoBeforeRoll = (await repo.watchHome().first).single;
    expect(tokyoBeforeRoll.daysLeft, -1);

    expect(await repo.rollOverdue(), 1);
    final afterRoll = (await repo.watch(created.id).first)!;
    expect(afterRoll.subscription.nextDueDate, LocalDate(2027, 1, 17));
  });
}
