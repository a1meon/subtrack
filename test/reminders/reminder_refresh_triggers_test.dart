import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/drift_device_settings_store.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/reminders/device_time_zone.dart';
import 'package:subtrack/reminders/reminder_refresh_triggers.dart';
import 'package:subtrack/reminders/reminder_scheduler.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;

import '../data/local/local_test_env.dart';
import '../support/factories.dart';
import '../support/fake_notification_gateway.dart';

void main() {
  group('ReminderRefreshTriggers (fake time)', () {
    late StreamController<Object?> timeChanges;
    late List<String> calls;
    late ReminderRefreshTriggers triggers;

    void setUpTriggers({Duration work = Duration.zero}) {
      timeChanges = StreamController<Object?>.broadcast();
      calls = [];
      Future<void> step(String name) async {
        calls.add('$name start');
        if (work > Duration.zero) await Future<void>.delayed(work);
      }

      triggers = ReminderRefreshTriggers(
        timeChanges: timeChanges.stream,
        refreshTimeZone: () => step('zone'),
        beforeReschedule: () => step('roll'),
        reschedule: () => step('reschedule'),
      )..start();
    }

    int refreshes() => calls.where((c) => c == 'reschedule start').length;

    test('resume trigger refreshes zone, rolls, reschedules', () {
      fakeAsync((async) {
        setUpTriggers();
        triggers.trigger('resume');
        async.elapse(const Duration(milliseconds: 299));
        expect(calls, isEmpty);
        async.elapse(const Duration(milliseconds: 1));
        expect(calls, ['zone start', 'roll start', 'reschedule start']);
      });
    });

    test('time zone and clock events trigger a refresh', () {
      fakeAsync((async) {
        setUpTriggers();
        timeChanges.add('timeZone');
        async.elapse(const Duration(seconds: 1));
        expect(refreshes(), 1);
        timeChanges.add('clock');
        async.elapse(const Duration(seconds: 1));
        expect(refreshes(), 2);
      });
    });

    test('a burst (zone + clock + significant + resume) refreshes once', () {
      fakeAsync((async) {
        setUpTriggers();
        timeChanges
          ..add('timeZone')
          ..add('clock');
        async.elapse(const Duration(milliseconds: 200));
        timeChanges.add('significant');
        triggers.trigger('resume');
        async.elapse(const Duration(milliseconds: 200));
        expect(refreshes(), 0); // timer restarted by each event
        async.elapse(const Duration(milliseconds: 100));
        expect(refreshes(), 1);
        async.elapse(const Duration(seconds: 5));
        expect(refreshes(), 1);
      });
    });

    test('events during a refresh cause exactly one more, never overlap', () {
      fakeAsync((async) {
        setUpTriggers(work: const Duration(seconds: 1));
        triggers.trigger('resume');
        async.elapse(const Duration(milliseconds: 300)); // refresh starts
        expect(calls, ['zone start']);
        timeChanges.add('clock');
        async.elapse(const Duration(milliseconds: 300));
        timeChanges.add('timeZone');
        async.elapse(const Duration(milliseconds: 300));
        // First refresh still running: no second "zone start" yet.
        expect(calls.where((c) => c == 'zone start'), hasLength(1));
        async.elapse(const Duration(seconds: 10));
        expect(refreshes(), 2);
        expect(calls, [
          'zone start',
          'roll start',
          'reschedule start',
          'zone start',
          'roll start',
          'reschedule start',
        ]);
      });
    });

    test('a failing step does not stop later refreshes', () {
      fakeAsync((async) {
        timeChanges = StreamController<Object?>.broadcast();
        var n = 0;
        var fail = true;
        triggers = ReminderRefreshTriggers(
          timeChanges: timeChanges.stream,
          refreshTimeZone: () async {},
          beforeReschedule: () async {
            if (fail) {
              fail = false;
              throw StateError('db');
            }
          },
          reschedule: () async => n++,
        )..start();
        triggers.trigger('resume');
        async.elapse(const Duration(seconds: 1));
        expect(n, 0);
        timeChanges
          ..addError(StateError('channel'))
          ..add('clock');
        async.elapse(const Duration(seconds: 1));
        expect(n, 1); // channel error ignored, next refresh runs
      });
    });

    test('nothing happens after dispose', () {
      fakeAsync((async) {
        setUpTriggers();
        triggers.trigger('resume');
        unawaited(triggers.dispose());
        async.elapse(const Duration(seconds: 1));
        triggers.trigger('resume');
        async.elapse(const Duration(seconds: 1));
        expect(calls, isEmpty);
      });
    });
  });

  group('time zone event end to end', () {
    late LocalTestEnv env;
    late FakeGateway gateway;
    late ReminderScheduler scheduler;
    late DeviceTimeZone dtz;
    late ReminderRefreshTriggers triggers;
    late StreamController<Object?> timeChanges;
    var osZone = 'Asia/Shanghai';

    setUp(() async {
      tz_data.initializeTimeZones();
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
      timeChanges = StreamController<Object?>.broadcast();
      triggers = ReminderRefreshTriggers(
        timeChanges: timeChanges.stream,
        refreshTimeZone: dtz.refresh,
        beforeReschedule: env.subscriptions.rollOverdue,
        reschedule: scheduler.rescheduleAll,
        debounce: const Duration(milliseconds: 20),
      )..start();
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
      await scheduler.rescheduleAll();
    });

    tearDown(() async {
      await triggers.dispose();
      await scheduler.dispose();
      await dtz.dispose();
      await env.dispose();
    });

    List<DateTime> scheduled() =>
        gateway.scheduled.values
            .map(
              (e) => DateTime.fromMillisecondsSinceEpoch(
                e.fireAt.millisecondsSinceEpoch,
                isUtc: true,
              ),
            )
            .toList()
          ..sort();

    Future<void> settle() async {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await triggers.idle;
    }

    test('zone change event reschedules in the new zone, once', () async {
      expect(scheduled(), [
        DateTime.utc(2026, 12, 22, 1),
        DateTime.utc(2026, 12, 24, 1),
      ]);
      final cancelsBefore = gateway.cancelAllCalls;

      osZone = 'America/Los_Angeles';
      timeChanges
        ..add('timeZone')
        ..add('clock')
        ..add('significant');
      await settle();

      expect(gateway.cancelAllCalls - cancelsBefore, 1);
      expect(scheduled(), [
        DateTime.utc(2026, 12, 22, 17),
        DateTime.utc(2026, 12, 24, 17),
      ]);
    });

    test('resume picks up a zone change that happened in background', () async {
      osZone = 'Europe/London';
      triggers.trigger('resume');
      await settle();
      expect(scheduled(), [
        DateTime.utc(2026, 12, 22, 9),
        DateTime.utc(2026, 12, 24, 9),
      ]);
    });

    test(
      'clock change across a reminder drops it on the next refresh',
      () async {
        env.clock.current = DateTime.utc(2026, 12, 23); // past the 3-day one
        timeChanges.add('clock');
        await settle();
        expect(scheduled(), [DateTime.utc(2026, 12, 24, 1)]);
      },
    );
  });
}
