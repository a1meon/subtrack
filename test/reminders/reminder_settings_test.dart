import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/local/drift_device_settings_store.dart';
import 'package:subtrack/domain/entities/reminder_settings.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/services/reminder_settings_validation.dart';
import 'package:subtrack/domain/services/reminder_settings_validation_exception.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/reminders/reminder_planner.dart';
import 'package:subtrack/reminders/reminder_scheduler.dart';

import '../data/local/local_test_env.dart';
import '../support/factories.dart';
import '../support/fake_notification_gateway.dart';

void main() {
  group('defaults', () {
    test('3 and 1 days before, 09:00, paused not reminded', () {
      const s = ReminderSettings();
      expect(s.offsets, [3, 1]);
      expect((s.hour, s.minute), (9, 0));
      expect(s.skipPaused, isTrue);
    });
  });

  group('DriftDeviceSettingsStore', () {
    late LocalTestEnv env;
    late DriftDeviceSettingsStore store;

    setUp(() {
      env = LocalTestEnv();
      store = DriftDeviceSettingsStore(env.db);
    });
    tearDown(() => env.dispose());

    test('unset → defaults', () async {
      expect(await store.reminderSettings(), const ReminderSettings());
    });

    test(
      'save and read back; stored in the local device_settings table',
      () async {
        const s = ReminderSettings(
          offsets: [7, 0],
          hour: 21,
          minute: 45,
          skipPaused: false,
        );
        await store.saveReminderSettings(s);
        expect(await store.reminderSettings(), s);
        final rows = await env.db.select(env.db.deviceSettings).get();
        expect(rows.map((r) => r.key), ['reminder_settings']);
        // Synced tables are untouched (device settings never sync, §8).
        expect(await env.db.select(env.db.subscriptions).get(), isEmpty);
      },
    );

    test('watch emits on change, not on identical saves', () async {
      final seen = <ReminderSettings>[];
      final sub = store.watchReminderSettings().listen(seen.add);
      await pumpEventQueue();
      await store.saveReminderSettings(const ReminderSettings(hour: 8));
      await pumpEventQueue();
      await store.saveReminderSettings(const ReminderSettings(hour: 8));
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.map((s) => s.hour), [9, 8]);
    });

    test('older saved value without new fields fills defaults', () async {
      await store.putJson('reminder_settings', {'hour': 7});
      expect(await store.reminderSettings(), const ReminderSettings(hour: 7));
    });

    test('unreadable value falls back to defaults', () async {
      await store.putJson('reminder_settings', {'hour': 'eight'});
      expect(await store.reminderSettings(), const ReminderSettings());
      await env.db
          .into(env.db.deviceSettings)
          .insertOnConflictUpdate(
            DeviceSettingsCompanion.insert(
              key: 'reminder_settings',
              value: 'not json',
            ),
          );
      expect(await store.reminderSettings(), const ReminderSettings());
      for (final nonMap in ['[1, 2, 3]', '"hello"', '42', 'null']) {
        await env.db
            .into(env.db.deviceSettings)
            .insertOnConflictUpdate(
              DeviceSettingsCompanion.insert(
                key: 'reminder_settings',
                value: nonMap,
              ),
            );
        expect(await store.watchJson('reminder_settings').first, isNull);
        expect(await store.reminderSettings(), const ReminderSettings());
      }
    });
  });

  group('database file', () {
    late Directory dir;
    setUp(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      dir = Directory.systemTemp.createTempSync('subtrack_settings');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('settings live in schema v3 and survive reopening', () async {
      final file = File('${dir.path}/subtrack.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      expect(db.schemaVersion, 3);
      await DriftDeviceSettingsStore(db)
          .saveReminderSettings(const ReminderSettings(hour: 6, minute: 30));
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), db.schemaVersion);
      expect(
        await DriftDeviceSettingsStore(db).reminderSettings(),
        const ReminderSettings(hour: 6, minute: 30),
      );
      await db.close();
    });
  });

  group('validation', () {
    test('valid settings, including no global offsets', () {
      expect(validateReminderSettings(const ReminderSettings()), isEmpty);
      expect(
        validateReminderSettings(
          const ReminderSettings(offsets: [], hour: 23, minute: 59),
        ),
        isEmpty,
      );
      expect(
        validateReminderSettings(
          const ReminderSettings(offsets: [365, 0], hour: 0),
        ),
        isEmpty,
      );
    });

    test('rejects bad offsets and times', () {
      expect(
        validateReminderSettings(const ReminderSettings(offsets: [-1])),
        hasLength(1),
      );
      expect(
        validateReminderSettings(const ReminderSettings(offsets: [366])),
        hasLength(1),
      );
      expect(
        validateReminderSettings(const ReminderSettings(offsets: [1, 1])),
        ['提醒天数不能重复'],
      );
      for (final (h, m) in [(24, 0), (-1, 0), (9, 60), (9, -1)]) {
        expect(validateReminderSettings(ReminderSettings(hour: h, minute: m)), [
          '提醒时间需在 00:00–23:59 之间',
        ]);
      }
    });

    test('normalize sorts offsets farthest first', () {
      expect(
        normalizeReminderSettings(const ReminderSettings(offsets: [0, 7, 1]))
            .offsets,
        [7, 1, 0],
      );
    });
  });

  group('ReminderScheduler settings', () {
    late LocalTestEnv env;
    late FakeGateway gateway;
    late ReminderScheduler scheduler;
    late String accountId;

    setUp(() async {
      env = LocalTestEnv();
      gateway = FakeGateway();
      scheduler = ReminderScheduler(
        subscriptions: env.subscriptions,
        settings: DriftDeviceSettingsStore(env.db),
        gateway: gateway,
        clock: env.clock,
        renew: (_) async {},
        debounce: const Duration(milliseconds: 1),
      );
      accountId = (await env.accounts.create(
        platformId: 'chatgpt',
        label: '工作号',
      )).id;
    });
    tearDown(() async {
      await scheduler.dispose();
      await env.dispose();
    });

    Future<String> add(
      String due, {
      List<int>? offsets,
      bool autoRenew = false,
    }) async => (await env.subscriptions.upsert(
      SubscriptionDraft(
        accountId: accountId,
        planName: 'Plus',
        priceMinor: 2000,
        currency: 'USD',
        cycle: BillingCycle.monthly,
        anchorDate: d(due),
        nextDueDate: d(due),
        autoRenew: autoRenew,
        reminderOffsets: offsets,
      ),
    )).id;

    List<DateTime> fireTimes() =>
        gateway.scheduled.values.map((e) => e.fireAt).toList()..sort();

    test('watchSettings starts with defaults', () async {
      expect(await scheduler.watchSettings().first, const ReminderSettings());
    });

    test('saving settings reschedules with the new values', () async {
      await add('2026-12-25');
      await scheduler.start();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(fireTimes(), [
        DateTime(2026, 12, 22, 9),
        DateTime(2026, 12, 24, 9),
      ]);

      final before = gateway.cancelAllCalls;
      await scheduler.updateSettings(
        const ReminderSettings(offsets: [0, 2], hour: 20, minute: 15),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(gateway.cancelAllCalls, greaterThan(before));
      expect(fireTimes(), [
        DateTime(2026, 12, 23, 20, 15),
        DateTime(2026, 12, 25, 20, 15),
      ]);
      // Stored normalized.
      expect((await scheduler.watchSettings().first).offsets, [2, 0]);
    });

    test('saving reschedules even before start()', () async {
      await add('2026-12-25');
      await scheduler.updateSettings(const ReminderSettings(hour: 8));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(fireTimes(), [
        DateTime(2026, 12, 22, 8),
        DateTime(2026, 12, 24, 8),
      ]);
    });

    test('invalid settings throw and are not saved', () async {
      await expectLater(
        scheduler.updateSettings(const ReminderSettings(hour: 24)),
        throwsA(isA<ReminderSettingsValidationException>()),
      );
      expect(await scheduler.watchSettings().first, const ReminderSettings());
    });

    test(
      'subscription offsets override the global ones; hour stays global',
      () async {
        await add('2026-12-25'); // global offsets
        await add('2026-12-28', offsets: [0]); // own offsets
        await scheduler.updateSettings(
          const ReminderSettings(offsets: [1], hour: 7),
        );
        await scheduler.rescheduleAll();
        expect(fireTimes(), [
          DateTime(2026, 12, 24, 7),
          DateTime(2026, 12, 28, 7),
        ]);
      },
    );

    test('empty own offsets mean no reminders for that subscription', () async {
      await add('2026-12-25', offsets: const []);
      await scheduler.rescheduleAll();
      expect(gateway.scheduled, isEmpty);
    });
  });

  group('paused switch (planner)', () {
    final now = DateTime(2026, 12, 17, 10);
    final paused = sub(
      id: 'paused',
      nextDueDate: d('2026-12-25'),
      autoRenew: false,
      status: SubscriptionStatus.paused,
    );
    final noAutoRenew = sub(
      id: 'manual',
      nextDueDate: d('2026-12-26'),
      autoRenew: false,
    );

    Set<String> remindedIds(ReminderSettings s) => {
      for (final r in planReminders(
        subscriptions: [paused, noAutoRenew],
        settings: s,
        now: now,
      ))
        ...r.subscriptionIds,
    };

    test('default (skipPaused) leaves paused out, auto-renew off stays', () {
      expect(remindedIds(const ReminderSettings()), {'manual'});
    });

    test('switch off reminds paused subscriptions too', () {
      expect(remindedIds(const ReminderSettings(skipPaused: false)), {
        'paused',
        'manual',
      });
    });
  });
}
