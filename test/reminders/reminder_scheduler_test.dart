import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/device_settings_store.dart';
import 'package:subtrack/domain/entities/reminder_settings.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/reminders/notification_gateway.dart';
import 'package:subtrack/reminders/reminder_scheduler.dart';

import '../data/local/local_test_env.dart';
import '../support/factories.dart';

class FakeGateway implements NotificationGateway {
  final scheduled =
      <
        int,
        ({
          DateTime fireAt,
          String title,
          String payload,
          NotificationCategory category,
        })
      >{};
  var cancelAllCalls = 0;
  void Function(NotificationEvent)? onEvent;
  bool permission = true;

  @override
  Future<void> initialize(void Function(NotificationEvent) onEvent) async =>
      this.onEvent = onEvent;

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime fireAt,
    required String title,
    required String body,
    required NotificationCategory category,
    required String payload,
  }) async => scheduled[id] = (
    fireAt: fireAt,
    title: title,
    payload: payload,
    category: category,
  );
}

void main() {
  late LocalTestEnv env;
  late FakeGateway gateway;
  late ReminderScheduler scheduler;
  late List<String> renewed;
  late String accountId;

  ReminderScheduler make({bool debug = true}) => ReminderScheduler(
    subscriptions: env.subscriptions,
    settings: DeviceSettingsStore(env.db),
    gateway: gateway,
    clock: env.clock,
    renew: (id) async {
      renewed.add(id);
      await env.subscriptions.renewOnePeriod(id);
    },
    debounce: const Duration(milliseconds: 1),
    debugBuild: debug,
  );

  Future<String> add(String due, {bool autoRenew = false}) async {
    final s = await env.subscriptions.upsert(
      SubscriptionDraft(
        accountId: accountId,
        planName: 'Plus',
        priceMinor: 2000,
        currency: 'USD',
        cycle: BillingCycle.monthly,
        anchorDate: d(due),
        nextDueDate: d(due),
        autoRenew: autoRenew,
      ),
    );
    return s.id;
  }

  setUp(() async {
    env = LocalTestEnv();
    gateway = FakeGateway();
    renewed = [];
    scheduler = make();
    accountId = (await env.accounts.create(
      platformId: 'chatgpt',
      label: '工作号',
    )).id;
  });

  tearDown(() async {
    await scheduler.dispose();
    await env.dispose();
  });

  test('reschedule cancels everything and schedules the plan', () async {
    await add('2026-12-25');
    await add('2026-12-25');
    await add('2026-12-30');
    await scheduler.rescheduleAll();
    expect(gateway.cancelAllCalls, 1);
    final byTime = gateway.scheduled.values.toList()
      ..sort((a, b) => a.fireAt.compareTo(b.fireAt));
    expect(byTime.map((e) => e.fireAt), [
      DateTime(2026, 12, 22, 9),
      DateTime(2026, 12, 24, 9),
      DateTime(2026, 12, 27, 9),
      DateTime(2026, 12, 29, 9),
    ]);
    expect(byTime.first.category, NotificationCategory.merged);
    expect(byTime.first.title, '3 天后有 2 个订阅即将到期');
    expect(byTime.last.category, NotificationCategory.single);
  });

  test('empty data schedules nothing', () async {
    await scheduler.rescheduleAll();
    expect(gateway.scheduled, isEmpty);
    expect(gateway.cancelAllCalls, 1);
  });

  test('never more than 60 pending', () async {
    for (var i = 0; i < 70; i++) {
      await add(d('2026-12-21').addDays(i).toString());
    }
    await scheduler.rescheduleAll();
    expect(gateway.scheduled, hasLength(60));
  });

  test('start follows subscription and settings changes', () async {
    await scheduler.start();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(gateway.scheduled, isEmpty);
    await add('2026-12-25');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(gateway.scheduled, hasLength(2));
    await scheduler.updateSettings(const ReminderSettings(offsets: [3, 1, 0]));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(gateway.scheduled, hasLength(3));
    expect(
      await scheduler.watchSettings().first,
      const ReminderSettings(offsets: [3, 1, 0]),
    );
  });

  test('tap emits subscription ids; renew action renews one period', () async {
    final id = await add('2026-12-25', autoRenew: true);
    await scheduler.start();
    await scheduler.rescheduleAll();
    final single = gateway.scheduled.values.firstWhere(
      (e) => e.category == NotificationCategory.single,
    );
    final opened = scheduler.openRequests.first;
    gateway.onEvent!((
      kind: NotificationEventKind.tapped,
      notificationId: 1,
      payload: single.payload,
    ));
    expect(await opened, [id]);

    gateway.onEvent!((
      kind: NotificationEventKind.renewed,
      notificationId: 1,
      payload: single.payload,
    ));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(renewed, [id]);
    final view = await env.subscriptions.watch(id).first;
    expect(view!.subscription.nextDueDate, d('2027-01-25'));
  });

  test(
    'snooze schedules the same text tomorrow and survives reschedule',
    () async {
      await add('2026-12-19');
      await scheduler.rescheduleAll();
      final original = gateway.scheduled.values.single;
      await scheduler.handleEvent((
        kind: NotificationEventKind.snoozed,
        notificationId: 1,
        payload: original.payload,
      ));
      await scheduler.rescheduleAll();
      final snoozed = gateway.scheduled.values.where(
        (e) => e.fireAt == DateTime(2026, 12, 18, 10),
      );
      expect(snoozed.single.title, original.title);
      // Once its time has passed it is dropped.
      env.clock.current = DateTime(2026, 12, 18, 11);
      await scheduler.rescheduleAll();
      expect(gateway.scheduled, isEmpty);
    },
  );

  test('bad payloads are ignored', () async {
    await scheduler.handleEvent((
      kind: NotificationEventKind.tapped,
      notificationId: null,
      payload: '{nope',
    ));
    await scheduler.handleEvent((
      kind: NotificationEventKind.tapped,
      notificationId: null,
      payload: null,
    ));
  });

  test(
    'test notification fires in 5 seconds and survives reschedule',
    () async {
      await scheduler.sendTestNotification();
      expect(
        gateway.scheduled[ReminderScheduler.testNotificationId]!.fireAt,
        env.clock.current.add(const Duration(seconds: 5)),
      );
      await scheduler.rescheduleAll();
      expect(gateway.scheduled, contains(ReminderScheduler.testNotificationId));
    },
  );

  test('debugFireIn copies the next reminder; no-op in release', () async {
    await add('2026-12-25');
    await scheduler.debugFireIn(const Duration(minutes: 1));
    final e = gateway.scheduled[ReminderScheduler.debugNotificationId]!;
    expect(e.fireAt, env.clock.current.add(const Duration(minutes: 1)));
    expect(e.title, 'ChatGPT · 工作号 3 天后到期');
    expect((jsonDecode(e.payload) as Map)['ids'], hasLength(1));

    final release = make(debug: false);
    gateway.scheduled.clear();
    await release.debugFireIn(const Duration(minutes: 1));
    expect(gateway.scheduled, isEmpty);
    await release.dispose();
  });

  test('watchUpcoming lists the next 14 days', () async {
    await add('2026-12-25');
    await add('2027-01-20');
    final upcoming = await scheduler
        .watchUpcoming(const Duration(days: 14))
        .first;
    expect(upcoming.map((r) => r.fireAt), [
      DateTime(2026, 12, 22, 9),
      DateTime(2026, 12, 24, 9),
    ]);
  });

  test('ensurePermission delegates to the gateway', () async {
    expect(await scheduler.ensurePermission(), isTrue);
    gateway.permission = false;
    expect(await scheduler.ensurePermission(), isFalse);
  });

  test('reschedules are serialized', () async {
    await add('2026-12-25');
    await Future.wait([for (var i = 0; i < 5; i++) scheduler.rescheduleAll()]);
    expect(gateway.cancelAllCalls, 5);
    expect(gateway.scheduled, hasLength(2));
  });
}
