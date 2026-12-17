import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_device_settings_store.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reader_service.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reminder_service.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_store.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_subscription_repository.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/read_result.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/domain/entities/subscription_snapshot.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/domain/value_objects/money.dart';

void main() {
  late InMemoryStore store;

  setUp(() {
    store = InMemoryStore(clock: FixedClock(DateTime(2026, 12, 17, 10)));
  });

  void unknownPrice(String id) {
    final i = store.subscriptions.indexWhere((s) => s.id == id);
    store.subscriptions[i] = store.subscriptions[i].copyWith(
      priceMinor: null,
      currency: null,
    );
  }

  group('InMemorySubscriptionRepository', () {
    test('renewOnePeriod works with an unknown price; undo restores', () async {
      unknownPrice('sub-3'); // Claude, due 2026-12-22, monthly
      final repo = InMemorySubscriptionRepository(store);
      final before = await repo.renewOnePeriod('sub-3');
      expect(before, LocalDate(2026, 12, 22));
      var s = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
      expect(s.nextDueDate, LocalDate(2027, 1, 22));
      expect(s.priceMinor, isNull);
      expect(s.manualFields, contains('nextDueDate'));

      await repo.setNextDueDate('sub-3', before);
      s = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
      expect(s.nextDueDate, LocalDate(2026, 12, 22));
      expect(s.manualFields, contains('nextDueDate'));
    });

    test('unknown id throws', () {
      final repo = InMemorySubscriptionRepository(store);
      expect(repo.renewOnePeriod('nope'), throwsArgumentError);
      expect(
        repo.setNextDueDate('nope', LocalDate(2027, 1, 1)),
        throwsArgumentError,
      );
    });
  });

  group('InMemoryDeviceSettingsStore', () {
    test('put, watch and delete', () async {
      final settings = InMemoryDeviceSettingsStore();
      addTearDown(settings.dispose);
      expect(await settings.watchJson('k').first, isNull);
      final seen = <Map<String, Object?>?>[];
      final sub = settings.watchJson('k').listen(seen.add);
      await pumpEventQueue();
      await settings.putJson('k', {'mode': 'dark'});
      await settings.putJson('other', {'x': 1});
      await settings.putJson('k', null);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [
        null,
        {'mode': 'dark'},
        null,
      ]);
    });

    test('values are copied', () async {
      final settings = InMemoryDeviceSettingsStore();
      final value = <String, Object?>{
        'list': <Object?>[1],
      };
      await settings.putJson('k', value);
      (value['list']! as List).add(2);
      expect(await settings.watchJson('k').first, {
        'list': [1],
      });
    });
  });

  group('InMemoryReaderService', () {
    test('prepareLogin: session key, homepage host, login detection', () async {
      final reader = InMemoryReaderService(store);
      final spec = await reader.prepareLogin('acc-claude');
      final account = store.accounts.firstWhere((a) => a.id == 'acc-claude');
      expect(spec.sessionKey, account.sessionKey);
      expect(spec.loginUrl, Uri.parse('https://claude.ai/login'));
      expect(spec.allowedHosts, ['claude.ai']);
      expect(spec.isLoggedIn(Uri.parse('https://claude.ai/login')), isFalse);
      expect(spec.isLoggedIn(Uri.parse('https://claude.ai/home')), isTrue);
      expect(spec.isLoggedIn(Uri.parse('https://evil.ai/home')), isFalse);
      expect(reader.prepareLogin('nope'), throwsArgumentError);
    });

    test('refresh returns each outcome and records the read status', () async {
      final reader = InMemoryReaderService(store);
      Future<ReadResult> run(FakeReadOutcome o) {
        reader.outcome = o;
        return reader.refresh('acc-claude');
      }

      ReadStatus status() =>
          store.accounts.firstWhere((a) => a.id == 'acc-claude').readStatus;

      final ok = await run(FakeReadOutcome.ok);
      expect(ok, isA<ReadOk>());
      expect((ok as ReadOk).snapshot.priceMinor, 2000);
      expect(status(), ReadStatus.ok);
      final partial = await run(FakeReadOutcome.partial) as ReadOk;
      expect(partial.snapshot.priceMinor, isNull);
      expect(
        await run(FakeReadOutcome.noSubscription),
        isA<ReadNoSubscription>(),
      );
      expect(status(), ReadStatus.ok);
      expect(await run(FakeReadOutcome.needsLogin), isA<ReadNeedsLogin>());
      expect(status(), ReadStatus.needsLogin);
      expect(await run(FakeReadOutcome.ruleError), isA<ReadRuleError>());
      expect(status(), ReadStatus.ruleError);
      expect(await run(FakeReadOutcome.unsupported), isA<ReadUnsupported>());
      expect(run(FakeReadOutcome.timeout), throwsA(isA<TimeoutException>()));
      await reader.logout('acc-claude');
      expect(status(), ReadStatus.never);
    });

    test('applySnapshot creates a subscription for an empty account', () async {
      final reader = InMemoryReaderService(store);
      store.subscriptions.removeWhere((s) => s.accountId == 'acc-claude');
      final conflicts = await reader.applySnapshot(
        'acc-claude',
        SubscriptionSnapshot(
          planName: 'Max',
          nextDueDate: LocalDate(2027, 1, 3),
        ),
      );
      expect(conflicts, isEmpty);
      final s = store.subscriptions.firstWhere(
        (s) => s.accountId == 'acc-claude',
      );
      expect(s.planName, 'Max');
      expect(s.priceMinor, isNull);
      expect(s.currency, isNull);
      expect(s.source, DataSource.webReader);
      expect(s.nextDueDate, LocalDate(2027, 1, 3));
    });

    test('applySnapshot merges, reports manual conflicts, resolves', () async {
      final reader = InMemoryReaderService(store);
      final i = store.subscriptions.indexWhere((s) => s.id == 'sub-3');
      store.subscriptions[i] = store.subscriptions[i].copyWith(
        manualFields: {'nextDueDate'},
      );
      final conflicts = await reader.applySnapshot(
        'acc-claude',
        SubscriptionSnapshot(
          planName: 'Max',
          nextDueDate: LocalDate(2027, 1, 5),
          priceMinor: 10000,
          currency: 'USD',
        ),
      );
      var s = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
      expect(s.planName, 'Max');
      expect(s.priceMinor, 10000);
      expect(s.nextDueDate, LocalDate(2026, 12, 22)); // manual kept
      expect(conflicts, hasLength(1));
      expect(conflicts.single.field, 'nextDueDate');
      expect(conflicts.single.readValue, LocalDate(2027, 1, 5));

      await reader.resolveConflict('sub-3', 'nextDueDate', useRead: true);
      s = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
      expect(s.nextDueDate, LocalDate(2027, 1, 5));
      expect(s.manualFields, isNot(contains('nextDueDate')));
    });

    test('a read price fills an unknown price as a pair', () async {
      unknownPrice('sub-3');
      final reader = InMemoryReaderService(store);
      await reader.applySnapshot(
        'acc-claude',
        const SubscriptionSnapshot(priceMinor: 2000, currency: 'USD'),
      );
      final s = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
      expect((s.priceMinor, s.currency), (2000, 'USD'));
    });

    test(
      'priceMinor conflict exposes Money values and resolves cleanly',
      () async {
        final reader = InMemoryReaderService(store);
        final i = store.subscriptions.indexWhere((s) => s.id == 'sub-3');
        store.subscriptions[i] = store.subscriptions[i].copyWith(
          priceMinor: 2500,
          currency: 'CNY',
          manualFields: const {'priceMinor', 'currency'},
        );
        final conflicts = await reader.applySnapshot(
          'acc-claude',
          const SubscriptionSnapshot(priceMinor: 2000, currency: 'USD'),
        );
        final priceConflict = conflicts.firstWhere(
          (c) => c.field == 'priceMinor',
        );
        expect(
          priceConflict.currentValue,
          const Money(priceMinor: 2500, currency: 'CNY'),
        );
        expect(
          priceConflict.readValue,
          const Money(priceMinor: 2000, currency: 'USD'),
        );

        await reader.resolveConflict('sub-3', 'priceMinor', useRead: true);
        await reader.resolveConflict('sub-3', 'currency', useRead: true);
        final s = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
        expect((s.priceMinor, s.currency), (2000, 'USD'));
        expect(s.manualFields, isEmpty);
      },
    );
  });

  group('InMemoryReminderService', () {
    test('checkPermissions reflects configured and updated state', () async {
      final defaultService = InMemoryReminderService();
      expect(await defaultService.checkPermissions(), isTrue);
      defaultService.permissionGranted = false;
      expect(await defaultService.checkPermissions(), isFalse);
      expect(await defaultService.ensurePermission(), isFalse);

      final deniedService = InMemoryReminderService(permissionGranted: false);
      expect(await deniedService.checkPermissions(), isFalse);
      deniedService.permissionGranted = true;
      expect(await deniedService.checkPermissions(), isTrue);
    });
  });
}
