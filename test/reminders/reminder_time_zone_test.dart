import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/drift_device_settings_store.dart';
import 'package:subtrack/domain/entities/reminder_settings.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reminders/device_time_zone.dart';
import 'package:subtrack/reminders/local_zone.dart';
import 'package:subtrack/reminders/notification_gateway.dart';
import 'package:subtrack/reminders/reminder_planner.dart';
import 'package:subtrack/reminders/reminder_scheduler.dart';
import 'package:subtrack/reminders/system_local_zone.dart';
import 'package:subtrack/reminders/tz_local_zone.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/local/local_test_env.dart';
import '../support/factories.dart';
import '../support/fake_notification_gateway.dart';

void main() {
  tz_data.initializeTimeZones();

  LocalZone zone(String id) => TzLocalZone(tz.getLocation(id));
  final shanghai = zone('Asia/Shanghai');
  final losAngeles = zone('America/Los_Angeles');
  final newYork = zone('America/New_York');

  DateTime utcInstant(DateTime t) => DateTime.fromMillisecondsSinceEpoch(
    t.millisecondsSinceEpoch,
    isUtc: true,
  );

  List<DateTime> plan(
    List<Subscription> subs,
    LocalZone z, {
    required DateTime now,
    ReminderSettings settings = const ReminderSettings(),
  }) => [
    for (final r in planReminders(
      subscriptions: subs,
      settings: settings,
      now: now,
      zone: z,
    ))
      utcInstant(r.fireAt),
  ];

  String wall(LocalZone z, DateTime instant) {
    final w = z.wallClock(instant);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${w.year}-${two(w.month)}-${two(w.day)} '
        '${two(w.hour)}:${two(w.minute)}';
  }

  group('time of day around midnight', () {
    final once = sub(nextDueDate: d('2027-01-01'), autoRenew: false);
    final now = DateTime.utc(2026, 12, 20);

    test('00:00 fires at the start of the local day', () {
      final times = plan(
        [once],
        shanghai,
        now: now,
        settings: const ReminderSettings(offsets: [1, 0], hour: 0),
      );
      expect(times, [
        DateTime.utc(2026, 12, 30, 16), // 12-31 00:00 +08:00
        DateTime.utc(2026, 12, 31, 16), // 01-01 00:00 +08:00
      ]);
      expect(times.map((t) => wall(shanghai, t)), [
        '2026-12-31 00:00',
        '2027-01-01 00:00',
      ]);
    });

    test('23:59 stays on the local day even when UTC is the next day', () {
      final times = plan(
        [once],
        losAngeles,
        now: now,
        settings: const ReminderSettings(offsets: [1], hour: 23, minute: 59),
      );
      expect(times, [DateTime.utc(2027, 1, 1, 7, 59)]);
      expect(wall(losAngeles, times.single), '2026-12-31 23:59');
    });

    test('"already past" is decided by the local clock just after '
        'midnight', () {
      // 2026-12-31 16:30 UTC = 2027-01-01 00:30 in Shanghai.
      final justAfter = DateTime.utc(2026, 12, 31, 16, 30);
      expect(
        plan(
          [once],
          shanghai,
          now: justAfter,
          settings: const ReminderSettings(offsets: [0], hour: 0),
        ),
        isEmpty,
      );
      expect(
        plan(
          [once],
          shanghai,
          now: justAfter,
          settings: const ReminderSettings(offsets: [0], hour: 1),
        ),
        [DateTime.utc(2026, 12, 31, 17)],
      );
    });
  });

  group('daylight saving (America/New_York)', () {
    final now = DateTime.utc(2027, 3, 1);

    test('offset follows the change; wall clock stays 09:00', () {
      final s = sub(nextDueDate: d('2027-03-15'), autoRenew: false);
      final times = plan(
        [s],
        newYork,
        now: now,
        settings: const ReminderSettings(offsets: [2, 1]),
      );
      expect(times, [
        DateTime.utc(2027, 3, 13, 14), // EST, -05:00
        DateTime.utc(2027, 3, 14, 13), // EDT, -04:00
      ]);
      expect(times.map((t) => wall(newYork, t)), [
        '2027-03-13 09:00',
        '2027-03-14 09:00',
      ]);
    });

    test('a skipped time (02:30 on spring-forward day) moves forward', () {
      final s = sub(nextDueDate: d('2027-03-14'), autoRenew: false);
      final t = plan(
        [s],
        newYork,
        now: now,
        settings: const ReminderSettings(offsets: [0], hour: 2, minute: 30),
      ).single;
      expect(t, DateTime.utc(2027, 3, 14, 7, 30));
      expect(wall(newYork, t), '2027-03-14 03:30');
    });

    test('a repeated time (01:30 on fall-back day) fires once, first', () {
      final s = sub(nextDueDate: d('2027-11-07'), autoRenew: false);
      final times = plan(
        [s],
        newYork,
        now: DateTime.utc(2027, 11, 1),
        settings: const ReminderSettings(offsets: [0], hour: 1, minute: 30),
      );
      expect(times, [DateTime.utc(2027, 11, 7, 5, 30)]); // EDT
    });
  });

  group('time zone switch', () {
    final s = sub(nextDueDate: d('2026-12-25'), autoRenew: false);

    test('same local dates and hour, different instants', () {
      final now = DateTime.utc(2026, 12, 17);
      final sh = plan([s], shanghai, now: now);
      final la = plan([s], losAngeles, now: now);
      expect(sh, [
        DateTime.utc(2026, 12, 22, 1),
        DateTime.utc(2026, 12, 24, 1),
      ]);
      expect(la, [
        DateTime.utc(2026, 12, 22, 17),
        DateTime.utc(2026, 12, 24, 17),
      ]);
      expect(sh.map((t) => wall(shanghai, t)), [
        '2026-12-22 09:00',
        '2026-12-24 09:00',
      ]);
      expect(la.map((t) => wall(losAngeles, t)), [
        '2026-12-22 09:00',
        '2026-12-24 09:00',
      ]);
    });

    test('a reminder already past in one zone can be ahead in another', () {
      // 12-22 02:00 UTC = 10:00 in Shanghai, 12-21 18:00 in Los Angeles.
      final now = DateTime.utc(2026, 12, 22, 2);
      expect(plan([s], shanghai, now: now), [DateTime.utc(2026, 12, 24, 1)]);
      expect(plan([s], losAngeles, now: now), [
        DateTime.utc(2026, 12, 22, 17),
        DateTime.utc(2026, 12, 24, 17),
      ]);
    });
  });

  group('DeviceTimeZone', () {
    test('resolves the OS identifier and reports changes', () async {
      String? id = 'Asia/Shanghai';
      final dtz = DeviceTimeZone(readIdentifier: () async => id);
      expect(dtz.current, isA<SystemLocalZone>());
      final seen = <String>[];
      final sub = dtz.watch().listen((z) => seen.add(z.name));
      await pumpEventQueue();

      expect(await dtz.refresh(), isTrue);
      expect(dtz.current.name, 'Asia/Shanghai');
      expect(await dtz.refresh(), isFalse);
      id = 'America/Los_Angeles';
      expect(await dtz.refresh(), isTrue);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.skip(1), ['Asia/Shanghai', 'America/Los_Angeles']);
      await dtz.dispose();
    });

    test('unknown or missing identifier falls back to process local', () async {
      String? id = 'Mars/Olympus_Mons';
      final dtz = DeviceTimeZone(readIdentifier: () async => id);
      await dtz.refresh();
      expect(dtz.current, isA<SystemLocalZone>());
      id = 'Asia/Shanghai';
      await dtz.refresh();
      id = null;
      expect(await dtz.refresh(), isTrue);
      expect(dtz.current, isA<SystemLocalZone>());
      final failing = DeviceTimeZone(
        readIdentifier: () async => throw StateError('no plugin'),
      );
      expect(await failing.refresh(), isFalse);
      await dtz.dispose();
      await failing.dispose();
    });

    test('refresh racing with dispose does not throw', () async {
      final read = Completer<String?>();
      final dtz = DeviceTimeZone(readIdentifier: () => read.future);
      final refreshing = dtz.refresh();
      await dtz.dispose();
      read.complete('Asia/Shanghai');
      expect(await refreshing, isFalse);
    });
  });

  group('ReminderScheduler across a time zone change', () {
    late LocalTestEnv env;
    late FakeGateway gateway;
    late ReminderScheduler scheduler;
    late DeviceTimeZone dtz;
    var osZone = 'Asia/Shanghai';

    setUp(() async {
      // 2026-12-17 02:00 UTC = 10:00 Shanghai.
      env = LocalTestEnv(now: DateTime.utc(2026, 12, 17, 2));
      gateway = FakeGateway();
      osZone = 'Asia/Shanghai';
      dtz = DeviceTimeZone(readIdentifier: () async => osZone);
      await dtz.refresh();
      scheduler = ReminderScheduler(
        subscriptions: env.subscriptions,
        settings: DriftDeviceSettingsStore(env.db),
        gateway: gateway,
        clock: env.clock,
        renew: (_) async {},
        timeZone: dtz,
        debounce: const Duration(milliseconds: 1),
      );
      final account = await env.accounts.create(
        platformId: 'chatgpt',
        label: '工作号',
      );
      await env.subscriptions.upsert(
        SubscriptionDraft(
          accountId: account.id,
          planName: 'Plus',
          priceMinor: 2000,
          currency: 'USD',
          cycle: BillingCycle.monthly,
          anchorDate: d('2026-12-25'),
          nextDueDate: d('2026-12-25'),
          autoRenew: false,
        ),
      );
    });
    tearDown(() async {
      await scheduler.dispose();
      await dtz.dispose();
      await env.dispose();
    });

    List<DateTime> scheduled() =>
        gateway.scheduled.values.map((e) => utcInstant(e.fireAt)).toList()
          ..sort();

    test('reschedule after the change uses the new zone', () async {
      await scheduler.rescheduleAll();
      expect(scheduled(), [
        DateTime.utc(2026, 12, 22, 1),
        DateTime.utc(2026, 12, 24, 1),
      ]);

      osZone = 'America/Los_Angeles';
      await dtz.refresh();
      await scheduler.rescheduleAll();
      expect(scheduled(), [
        DateTime.utc(2026, 12, 22, 17),
        DateTime.utc(2026, 12, 24, 17),
      ]);
    });

    test('upcoming list follows the zone', () async {
      final lists = <List<DateTime>>[];
      final sub = scheduler
          .watchUpcoming(const Duration(days: 14))
          .listen((l) => lists.add([for (final r in l) r.fireAt]));
      await pumpEventQueue();
      osZone = 'America/Los_Angeles';
      await dtz.refresh();
      await pumpEventQueue();
      await sub.cancel();
      expect(utcInstant(lists.first.first), DateTime.utc(2026, 12, 22, 1));
      expect(utcInstant(lists.last.first), DateTime.utc(2026, 12, 22, 17));
    });

    test(
      'upcoming fireAt exposes local wall clock date and time in non-UTC zones',
      () async {
        // Default settings: 3 & 1 days before 2026-12-25 at 09:00.
        osZone = 'America/Los_Angeles';
        await dtz.refresh();
        final laUpcoming = await scheduler
            .watchUpcoming(const Duration(days: 14))
            .first;
        expect(laUpcoming, hasLength(2));
        final first = laUpcoming.first.fireAt;
        // 2026-12-22 09:00 PST = 2026-12-22 17:00 UTC.
        expect(LocalDate.fromDateTime(first), d('2026-12-22'));
        expect((first.hour, first.minute), (9, 0));
        expect(LocalDate.fromDateTime(first).daysUntil(d('2026-12-25')), 3);
        expect(first.isAtSameMomentAs(DateTime.utc(2026, 12, 22, 17)), isTrue);

        // Cross-midnight (west of UTC): LA 23:30 on 12-24 is 12-25 07:30 UTC.
        await scheduler.updateSettings(
          const ReminderSettings(offsets: [1], hour: 23, minute: 30),
        );
        final laLate =
            (await scheduler.watchUpcoming(const Duration(days: 14)).first)
                .single
                .fireAt;
        expect(LocalDate.fromDateTime(laLate), d('2026-12-24'));
        expect((laLate.hour, laLate.minute), (23, 30));
        expect(LocalDate.fromDateTime(laLate).daysUntil(d('2026-12-25')), 1);
        expect(
          laLate.isAtSameMomentAs(DateTime.utc(2026, 12, 25, 7, 30)),
          isTrue,
        );

        // Cross-midnight (east of UTC): Shanghai 00:30 on 12-25 is 12-24 16:30 UTC.
        osZone = 'Asia/Shanghai';
        await dtz.refresh();
        await scheduler.updateSettings(
          const ReminderSettings(offsets: [0], hour: 0, minute: 30),
        );
        final shEarly =
            (await scheduler.watchUpcoming(const Duration(days: 14)).first)
                .single
                .fireAt;
        expect(LocalDate.fromDateTime(shEarly), d('2026-12-25'));
        expect((shEarly.hour, shEarly.minute), (0, 30));
        expect(LocalDate.fromDateTime(shEarly).daysUntil(d('2026-12-25')), 0);
        expect(
          shEarly.isAtSameMomentAs(DateTime.utc(2026, 12, 24, 16, 30)),
          isTrue,
        );
      },
    );

    test('snooze is tomorrow at the same wall-clock time', () async {
      await scheduler.start();
      gateway.onEvent!((
        kind: NotificationEventKind.snoozed,
        notificationId: 1,
        payload: '{"ids":["x"],"t":"t","b":"b","c":"single"}',
      ));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      // now = 12-17 10:00 Shanghai → 12-18 10:00 Shanghai.
      expect(scheduled(), contains(DateTime.utc(2026, 12, 18, 2)));
    });
  });
}
