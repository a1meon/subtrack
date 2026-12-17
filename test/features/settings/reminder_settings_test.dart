import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/device_settings_store.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_device_settings_store.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reminder_service.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_store.dart';
import 'package:subtrack/domain/entities/reminder_settings.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/features/settings/reminder_controller.dart';

import '../../helpers/pump_app.dart';

class _SpyReminderService extends InMemoryReminderService {
  _SpyReminderService({super.permissionGranted});

  int checkCalls = 0;
  int ensureCalls = 0;
  Completer<bool>? pendingCheck;
  Completer<bool>? pendingEnsure;

  @override
  Future<bool> checkPermissions() async {
    checkCalls++;
    final pending = pendingCheck;
    if (pending != null) return pending.future;
    return super.checkPermissions();
  }

  @override
  Future<bool> ensurePermission() async {
    ensureCalls++;
    final pending = pendingEnsure;
    if (pending != null) return pending.future;
    return super.ensurePermission();
  }
}

class _ControlledSettingsStore implements DeviceSettingsStore {
  final _controllers = <String, StreamController<Map<String, Object?>?>>{};
  int putCalls = 0;

  void emit(String key, Map<String, Object?>? value) {
    _controllers[key]?.add(value);
  }

  @override
  Stream<Map<String, Object?>?> watchJson(String key) =>
      (_controllers[key] ??=
              StreamController<Map<String, Object?>?>.broadcast())
          .stream;

  @override
  Future<void> putJson(String key, Map<String, Object?>? value) async {
    putCalls++;
  }

  Future<void> dispose() async {
    for (final c in _controllers.values) {
      await c.close();
    }
  }
}

void main() {
  testWidgets('defaults: 3 and 1 days on, due day off; toggles persist', (
    tester,
  ) async {
    final c = await pumpApp(tester, location: '/settings/reminders');
    expect(find.text('提前 3 天'), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('每台设备都会各自提醒。提醒设置只对这台设备生效。'), findsOneWidget);
    expect(find.text('接下来 14 天没有提醒'), findsOneWidget);
    final switches = find.byType(Switch);
    expect(tester.widget<Switch>(switches.at(0)).value, isTrue);
    expect(tester.widget<Switch>(switches.at(2)).value, isFalse);
    await tester.tap(switches.at(2));
    await tester.pumpAndSettle();
    final s = await c.read(reminderServiceProvider).watchSettings().first;
    expect(s, const ReminderSettings(offsets: [3, 1, 0]));
  });

  testWidgets('test notification gives feedback', (tester) async {
    await pumpApp(tester, location: '/settings/reminders');
    await tester.tap(find.text('发送一条测试通知'));
    await tester.pump();
    expect(find.text('5 秒后会收到一条测试通知'), findsOneWidget);
  });

  group('NotificationPermission sync & ensureIfNeeded', () {
    ProviderContainer makeContainer({
      required _SpyReminderService reminder,
      DeviceSettingsStore? settings,
      bool seed = false,
      bool registerTearDown = true,
    }) {
      final clock = FixedClock(testNow);
      final deviceSettings = settings ?? InMemoryDeviceSettingsStore();
      if (settings == null) {
        addTearDown((deviceSettings as InMemoryDeviceSettingsStore).dispose);
      }
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          useFakeDataProvider.overrideWithValue(true),
          inMemoryStoreProvider.overrideWith((ref) {
            final store = InMemoryStore(clock: clock, seed: seed);
            ref.onDispose(store.dispose);
            return store;
          }),
          deviceSettingsStoreProvider.overrideWithValue(deviceSettings),
          reminderServiceProvider.overrideWithValue(reminder),
        ],
      );
      if (registerTearDown) addTearDown(container.dispose);
      return container;
    }

    test(
      'fresh install with no subscriptions stays null on read-only sync',
      () async {
        final reminder = _SpyReminderService(permissionGranted: false);
        final container = makeContainer(reminder: reminder, seed: false);

        final result = await container
            .read(notificationPermissionProvider.notifier)
            .sync();
        expect(result, isNull);
        expect(container.read(notificationPermissionProvider), isNull);
        expect(reminder.checkCalls, 1);
        expect(reminder.ensureCalls, 0);
      },
    );

    test('sync reflects disabled status when previously asked or subscriptions exist', () async {
      final reminder = _SpyReminderService(permissionGranted: false);
      final settings = InMemoryDeviceSettingsStore();
      addTearDown(settings.dispose);
      await settings.putJson(notificationPermissionAskedKey, const {
        'asked': true,
      });

      final container = makeContainer(
        reminder: reminder,
        settings: settings,
        seed: false,
      );
      final result = await container
          .read(notificationPermissionProvider.notifier)
          .sync();
      expect(result, isFalse);
      expect(container.read(notificationPermissionProvider), isFalse);
      expect(reminder.checkCalls, 1);
      expect(reminder.ensureCalls, 0);

      // User re-enables in OS settings and resumes.
      reminder.permissionGranted = true;
      expect(
        await container.read(notificationPermissionProvider.notifier).sync(),
        isTrue,
      );
      expect(container.read(notificationPermissionProvider), isTrue);
    });

    test(
      'sync detects permission disabled after previously being granted',
      () async {
        final reminder = _SpyReminderService(permissionGranted: true);
        final settings = InMemoryDeviceSettingsStore();
        addTearDown(settings.dispose);

        final firstLaunch = makeContainer(
          reminder: reminder,
          settings: settings,
          seed: false,
        );
        expect(
          await firstLaunch
              .read(notificationPermissionProvider.notifier)
              .sync(),
          isTrue,
        );

        // User disables notifications in OS settings and restarts app.
        reminder.permissionGranted = false;
        final secondLaunch = makeContainer(
          reminder: reminder,
          settings: settings,
          seed: false,
        );
        expect(
          await secondLaunch
              .read(notificationPermissionProvider.notifier)
              .sync(),
          isFalse,
        );
        expect(secondLaunch.read(notificationPermissionProvider), isFalse);
        expect(reminder.ensureCalls, 0);
      },
    );

    test('ensureIfNeeded prompts once and persists asked flag', () async {
      final reminder = _SpyReminderService(permissionGranted: false);
      final settings = InMemoryDeviceSettingsStore();
      addTearDown(settings.dispose);
      final container = makeContainer(
        reminder: reminder,
        settings: settings,
        seed: false,
      );

      final first = await container
          .read(notificationPermissionProvider.notifier)
          .ensureIfNeeded();
      expect(first, isFalse);
      expect(reminder.ensureCalls, 1);
      expect(container.read(notificationPermissionProvider), isFalse);

      // Subsequent save does not re-prompt.
      final second = await container
          .read(notificationPermissionProvider.notifier)
          .ensureIfNeeded();
      expect(second, isFalse);
      expect(reminder.ensureCalls, 1);
    });

    test('sync does not throw UnmountedRefException when container disposes in flight (success & error)', () async {
      // Case 1: checkPermissions completes with true after dispose.
      final checkCompleter = Completer<bool>();
      final reminder = _SpyReminderService()..pendingCheck = checkCompleter;
      final settings = _ControlledSettingsStore();
      addTearDown(settings.dispose);
      final container = makeContainer(
        reminder: reminder,
        settings: settings,
        registerTearDown: false,
      );

      final future = container
          .read(notificationPermissionProvider.notifier)
          .sync();
      container.dispose();
      checkCompleter.complete(true);
      expect(await future, isNull);
      expect(settings.putCalls, 0);

      // Case 2: checkPermissions throws after dispose.
      final errorCompleter = Completer<bool>();
      final reminder2 = _SpyReminderService()..pendingCheck = errorCompleter;
      final container2 = makeContainer(
        reminder: reminder2,
        settings: settings,
        registerTearDown: false,
      );
      final errorFuture = container2
          .read(notificationPermissionProvider.notifier)
          .sync();
      container2.dispose();
      errorCompleter.completeError(StateError('os error'));
      expect(await errorFuture, isNull);

      // Case 3: _wasAsked pending when container disposes.
      final reminder3 = _SpyReminderService(permissionGranted: false);
      final container3 = makeContainer(
        reminder: reminder3,
        settings: settings,
        registerTearDown: false,
      );
      final askedFuture = container3
          .read(notificationPermissionProvider.notifier)
          .sync();
      await Future<void>.delayed(Duration.zero);
      container3.dispose();
      settings.emit(notificationPermissionAskedKey, const {'asked': true});
      expect(await askedFuture, isNull);
    });

    test('ensure does not touch ref or throw when container disposes while awaiting permission', () async {
      final ensureCompleter = Completer<bool>();
      final reminder = _SpyReminderService()..pendingEnsure = ensureCompleter;
      final settings = _ControlledSettingsStore();
      addTearDown(settings.dispose);
      final container = makeContainer(
        reminder: reminder,
        settings: settings,
        registerTearDown: false,
      );

      final future = container
          .read(notificationPermissionProvider.notifier)
          .ensure();
      container.dispose();
      ensureCompleter.complete(true);
      expect(await future, isTrue);
      expect(settings.putCalls, 0);
    });

    test('ensureIfNeeded does not touch state or ensure after container disposes during _wasAsked', () async {
      final reminder = _SpyReminderService(permissionGranted: false);
      final settings = _ControlledSettingsStore();
      addTearDown(settings.dispose);
      final container = makeContainer(
        reminder: reminder,
        settings: settings,
        registerTearDown: false,
      );

      final future = container
          .read(notificationPermissionProvider.notifier)
          .ensureIfNeeded();
      await Future<void>.delayed(Duration.zero);
      container.dispose();
      settings.emit(notificationPermissionAskedKey, null);
      expect(await future, isFalse);
      expect(reminder.ensureCalls, 0);
    });
  });
}
