import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/appearance.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/window_appearance.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/local/drift_device_settings_store.dart';
import 'package:subtrack/data/repositories/device_settings_store.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_device_settings_store.dart';
import 'package:subtrack/domain/entities/appearance_settings.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/reminders/device_time_zone.dart';
import 'package:subtrack/reminders/tz_local_zone.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/local/local_test_env.dart';
import '../helpers/pump_app.dart';

void main() {
  setUpAll(tz_data.initializeTimeZones);

  group('AppearanceSettings pure domain & boundary logic', () {
    test('defaults to system mode with 07:00-19:00 (420-1140) window', () {
      const defaults = AppearanceSettings();
      expect(defaults.mode, AppAppearanceMode.system);
      expect(defaults.dayStartMinutes, 420);
      expect(defaults.dayEndMinutes, 1140);
      expect(defaults.toJson(), {
        'mode': 'system',
        'dayStartMinutes': 420,
        'dayEndMinutes': 1140,
      });
    });

    test('falls back cleanly on null, legacy V1/V2, or corrupted JSON', () {
      expect(
        AppearanceSettings.fromJsonOrDefault(null),
        const AppearanceSettings(),
      );
      // Explicit persisted "dark" is preserved for existing users.
      expect(
        AppearanceSettings.fromJsonOrDefault({'mode': 'dark'}),
        const AppearanceSettings(
          mode: AppAppearanceMode.dark,
          dayStartMinutes: 420,
          dayEndMinutes: 1140,
        ),
      );
      // Legacy V1 JSON without schedule bounds.
      expect(
        AppearanceSettings.fromJsonOrDefault({'mode': 'light'}),
        const AppearanceSettings(
          mode: AppAppearanceMode.light,
          dayStartMinutes: 420,
          dayEndMinutes: 1140,
        ),
      );
      // Corrupt mode & out-of-range bounds fall back to system & 420..1140.
      expect(
        AppearanceSettings.fromJsonOrDefault({
          'mode': 'sepia',
          'dayStartMinutes': -10,
          'dayEndMinutes': 2000,
        }),
        const AppearanceSettings(),
      );
      expect(
        AppearanceSettings.fromJsonOrDefault({
          'mode': 123,
          'dayStartMinutes': '07:00',
          'dayEndMinutes': null,
        }),
        const AppearanceSettings(),
      );
    });

    test('scheduled regular window 07:00-19:00 exact boundaries', () {
      final shanghai = TzLocalZone(tz.getLocation('Asia/Shanghai'));
      const settings = AppearanceSettings(
        mode: AppAppearanceMode.scheduled,
        dayStartMinutes: 420, // 07:00
        dayEndMinutes: 1140, // 19:00
      );

      // Helper for Asia/Shanghai (+08:00): subtract 8h for UTC.
      DateTime shanghaiTime(int h, int m) =>
          DateTime.utc(2026, 12, 17, h, m).subtract(const Duration(hours: 8));

      expect(
        resolveAppearanceThemeMode(
          settings,
          shanghaiTime(6, 59),
          zone: shanghai,
        ),
        ThemeMode.dark,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          shanghaiTime(7, 0),
          zone: shanghai,
        ),
        ThemeMode.light,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          shanghaiTime(12, 0),
          zone: shanghai,
        ),
        ThemeMode.light,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          shanghaiTime(18, 59),
          zone: shanghai,
        ),
        ThemeMode.light,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          shanghaiTime(19, 0),
          zone: shanghai,
        ),
        ThemeMode.dark,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          shanghaiTime(23, 59),
          zone: shanghai,
        ),
        ThemeMode.dark,
      );
    });

    test('scheduled cross-midnight window 22:00-06:00 exact boundaries', () {
      final utc = TzLocalZone(tz.UTC);
      const settings = AppearanceSettings(
        mode: AppAppearanceMode.scheduled,
        dayStartMinutes: 22 * 60, // 1320 (22:00)
        dayEndMinutes: 6 * 60, // 360 (06:00)
      );

      expect(
        resolveAppearanceThemeMode(
          settings,
          DateTime.utc(2026, 12, 17, 21, 59),
          zone: utc,
        ),
        ThemeMode.dark,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          DateTime.utc(2026, 12, 17, 22, 0),
          zone: utc,
        ),
        ThemeMode.light,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          DateTime.utc(2026, 12, 18, 0, 0),
          zone: utc,
        ),
        ThemeMode.light,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          DateTime.utc(2026, 12, 18, 5, 59),
          zone: utc,
        ),
        ThemeMode.light,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          DateTime.utc(2026, 12, 18, 6, 0),
          zone: utc,
        ),
        ThemeMode.dark,
      );
    });

    test('equal start and end minutes stays dark and has no transition', () {
      final utc = TzLocalZone(tz.UTC);
      const settings = AppearanceSettings(
        mode: AppAppearanceMode.scheduled,
        dayStartMinutes: 420,
        dayEndMinutes: 420,
      );
      expect(
        resolveAppearanceThemeMode(
          settings,
          DateTime.utc(2026, 12, 17, 7, 0),
          zone: utc,
        ),
        ThemeMode.dark,
      );
      expect(
        nextAppearanceTransition(
          settings,
          DateTime.utc(2026, 12, 17, 7, 0),
          zone: utc,
        ),
        isNull,
      );
    });

    test('nextAppearanceTransition computes exact next flip instant', () {
      final utc = TzLocalZone(tz.UTC);
      const settings = AppearanceSettings(
        mode: AppAppearanceMode.scheduled,
        dayStartMinutes: 420, // 07:00
        dayEndMinutes: 1140, // 19:00
      );

      expect(
        nextAppearanceTransition(
          settings,
          DateTime.utc(2026, 12, 17, 6, 30),
          zone: utc,
        ),
        DateTime.utc(2026, 12, 17, 7, 0),
      );
      expect(
        nextAppearanceTransition(
          settings,
          DateTime.utc(2026, 12, 17, 7, 0),
          zone: utc,
        ),
        DateTime.utc(2026, 12, 17, 19, 0),
      );
      expect(
        nextAppearanceTransition(
          settings,
          DateTime.utc(2026, 12, 17, 20, 0),
          zone: utc,
        ),
        DateTime.utc(2026, 12, 18, 7, 0),
      );
    });
  });

  group('Appearance & AppearanceSettingsController providers', () {
    test(
      'choice and schedule are saved and restored across restarts',
      () async {
        final store = InMemoryDeviceSettingsStore();
        ProviderContainer launch() {
          final c = ProviderContainer(
            overrides: [
              deviceSettingsStoreProvider.overrideWithValue(store),
              clockProvider.overrideWithValue(
                FixedClock(DateTime.utc(2026, 12, 17, 10, 0)),
              ),
              deviceTimeZoneProvider.overrideWithValue(
                DeviceTimeZone(
                  readIdentifier: () async => 'Etc/UTC',
                  fallback: TzLocalZone(tz.UTC),
                ),
              ),
              appearanceTimeChangesProvider.overrideWith(
                (ref) => const Stream<Object?>.empty(),
              ),
            ],
          );
          addTearDown(c.dispose);
          return c;
        }

        final first = launch();
        await first.read(appearanceProvider.notifier).load();
        expect(first.read(appearanceProvider), ThemeMode.system);
        await first.read(appearanceProvider.notifier).set(ThemeMode.light);
        expect(await store.watchJson(appearanceSettingsKey).first, {
          'mode': 'light',
          'dayStartMinutes': 420,
          'dayEndMinutes': 1140,
        });
        first.dispose();

        final second = launch();
        await second.read(appearanceProvider.notifier).load();
        expect(second.read(appearanceProvider), ThemeMode.light);

        await second
            .read(appearanceProvider.notifier)
            .setSchedule(dayStartMinutes: 480, dayEndMinutes: 1200);
        expect(second.read(appearanceProvider), ThemeMode.light);
        expect(await store.watchJson(appearanceSettingsKey).first, {
          'mode': 'scheduled',
          'dayStartMinutes': 480,
          'dayEndMinutes': 1200,
        });
        second.dispose();

        final third = launch();
        await third.read(appearanceProvider.notifier).load();
        expect(
          third.read(appearanceSettingsControllerProvider),
          const AppearanceSettings(
            mode: AppAppearanceMode.scheduled,
            dayStartMinutes: 480,
            dayEndMinutes: 1200,
          ),
        );
        expect(third.read(appearanceProvider), ThemeMode.light);
      },
    );

    test(
      'store updates & corrupted JSON fallback to system in live provider',
      () async {
        final store = InMemoryDeviceSettingsStore();
        final c = ProviderContainer(
          overrides: [
            deviceSettingsStoreProvider.overrideWithValue(store),
            appearanceTimeChangesProvider.overrideWith(
              (ref) => const Stream<Object?>.empty(),
            ),
          ],
        );
        addTearDown(c.dispose);
        final sub = c.listen(appearanceProvider, (_, _) {});
        addTearDown(sub.close);

        expect(c.read(appearanceProvider), ThemeMode.system);
        await store.putJson(appearanceSettingsKey, {'mode': 'light'});
        await pumpEventQueue();
        expect(c.read(appearanceProvider), ThemeMode.light);

        // Corrupt mode falls back to default system.
        await store.putJson(appearanceSettingsKey, {'mode': 'sepia'});
        await pumpEventQueue();
        expect(c.read(appearanceProvider), ThemeMode.system);
      },
    );

    test(
      'scheduled mode reacts to DeviceTimeZone change and system time events',
      () async {
        final store = InMemoryDeviceSettingsStore();
        var zoneId = 'Etc/UTC';
        final tzController = DeviceTimeZone(
          readIdentifier: () async => zoneId,
          fallback: TzLocalZone(tz.UTC),
        );
        addTearDown(tzController.dispose);

        final clock = TestClock(DateTime.utc(2026, 12, 17, 1, 0));
        final timeEvents = StreamController<Object?>.broadcast();
        addTearDown(timeEvents.close);

        final c = ProviderContainer(
          overrides: [
            deviceSettingsStoreProvider.overrideWithValue(store),
            clockProvider.overrideWithValue(clock),
            deviceTimeZoneProvider.overrideWithValue(tzController),
            appearanceTimeChangesProvider.overrideWith(
              (ref) => timeEvents.stream,
            ),
          ],
        );
        addTearDown(c.dispose);
        final sub = c.listen(appearanceProvider, (_, _) {});
        addTearDown(sub.close);

        // At 01:00 UTC: dark under UTC (01:00 not in 07:00..19:00).
        await c
            .read(appearanceProvider.notifier)
            .setMode(AppAppearanceMode.scheduled);
        await pumpEventQueue();
        expect(c.read(appearanceProvider), ThemeMode.dark);

        // Switch timezone to Asia/Shanghai (+08:00 -> 09:00 local): becomes light!
        zoneId = 'Asia/Shanghai';
        await tzController.refresh();
        await pumpEventQueue();
        expect(c.read(appearanceProvider), ThemeMode.light);

        // Advance clock to 11:00 UTC (19:00 Asia/Shanghai) and fire time event -> dark!
        clock.current = DateTime.utc(2026, 12, 17, 11, 0);
        timeEvents.add('clock');
        await pumpEventQueue();
        expect(c.read(appearanceProvider), ThemeMode.dark);
      },
    );

    test('themeModeFromName and appearanceModeFromName', () {
      expect(themeModeFromName('dark'), ThemeMode.dark);
      expect(themeModeFromName('light'), ThemeMode.light);
      expect(themeModeFromName('system'), ThemeMode.system);
      expect(themeModeFromName(null), isNull);
      expect(themeModeFromName(3), isNull);

      expect(appearanceModeFromName('dark'), AppAppearanceMode.dark);
      expect(appearanceModeFromName('light'), AppAppearanceMode.light);
      expect(appearanceModeFromName('system'), AppAppearanceMode.system);
      expect(appearanceModeFromName('scheduled'), AppAppearanceMode.scheduled);
      expect(appearanceModeFromName('invalid'), isNull);
    });

    testWidgets('settings page writes the appearance to the device store', (
      tester,
    ) async {
      final c = await pumpApp(tester, location: '/settings');
      expect(c.read(appearanceProvider), ThemeMode.system);
      await tester.tap(find.text('浅色'));
      await tester.pumpAndSettle();
      expect(c.read(appearanceProvider), ThemeMode.light);
      expect(
        await c.read(deviceSettingsStoreProvider).watchJson('appearance').first,
        {'mode': 'light', 'dayStartMinutes': 420, 'dayEndMinutes': 1140},
      );
      await tester.tap(find.text('深色'));
      await tester.pumpAndSettle();
      expect(c.read(appearanceProvider), ThemeMode.dark);
      expect(
        await c.read(deviceSettingsStoreProvider).watchJson('appearance').first,
        {'mode': 'dark', 'dayStartMinutes': 420, 'dayEndMinutes': 1140},
      );
      await tester.tap(find.text('跟随系统'));
      await tester.pumpAndSettle();
      expect(c.read(appearanceProvider), ThemeMode.system);
      expect(
        await c.read(deviceSettingsStoreProvider).watchJson('appearance').first,
        {'mode': 'system', 'dayStartMinutes': 420, 'dayEndMinutes': 1140},
      );

      // Switch to 4th mode: 定时 (scheduled), verify day/night adjusters expand
      // and persist updated schedule bounds to AppearanceSettingsController.
      await tester.tap(find.text('定时'));
      await tester.pumpAndSettle();
      expect(
        c.read(appearanceSettingsControllerProvider).mode,
        AppAppearanceMode.scheduled,
      );
      expect(find.text('日间浅色起点'), findsOneWidget);
      expect(find.text('夜间深色起点'), findsOneWidget);
      expect(find.text('07:00'), findsOneWidget);
      expect(find.text('19:00'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('appearance_day_inc')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('appearance_night_dec')));
      await tester.pumpAndSettle();

      expect(
        c.read(appearanceSettingsControllerProvider),
        const AppearanceSettings(
          mode: AppAppearanceMode.scheduled,
          dayStartMinutes: 480, // 08:00
          dayEndMinutes: 1080, // 18:00
        ),
      );
      expect(
        await c.read(deviceSettingsStoreProvider).watchJson('appearance').first,
        {'mode': 'scheduled', 'dayStartMinutes': 480, 'dayEndMinutes': 1080},
      );
    });

    test('appearance persists in DriftDeviceSettingsStore and recovers from corrupt DB JSON', () async {
      final env = LocalTestEnv();
      addTearDown(env.dispose);
      final store = DriftDeviceSettingsStore(env.db);

      expect(await store.appearanceSettings(), const AppearanceSettings());

      await store.saveAppearanceSettings(
        const AppearanceSettings(
          mode: AppAppearanceMode.scheduled,
          dayStartMinutes: 1320,
          dayEndMinutes: 360,
        ),
      );
      expect(
        await store.appearanceSettings(),
        const AppearanceSettings(
          mode: AppAppearanceMode.scheduled,
          dayStartMinutes: 1320,
          dayEndMinutes: 360,
        ),
      );

      // Corrupt raw JSON in device_settings table falls back to dark default.
      await env.db
          .into(env.db.deviceSettings)
          .insertOnConflictUpdate(
            DeviceSettingsCompanion.insert(
              key: appearanceSettingsKey,
              value: '{not valid json',
            ),
          );
      expect(await store.appearanceSettings(), const AppearanceSettings());
    });

    testWidgets('syncWindowAppearance notifies macOS runner and skips iOS', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(windowAppearanceChannel, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(windowAppearanceChannel, null),
      );

      await syncWindowAppearance(
        ThemeMode.dark,
        platform: TargetPlatform.macOS,
      );
      await syncWindowAppearance(
        ThemeMode.system,
        platform: TargetPlatform.macOS,
      );
      await syncWindowAppearance(ThemeMode.dark, platform: TargetPlatform.iOS);

      expect(calls, hasLength(2));
      expect(calls[0].method, 'setAppearance');
      expect(calls[0].arguments, 'dark');
      expect(calls[1].arguments, 'system');
    });

    test('load() with active appearanceProvider listener switches to persisted light without UnmountedRefException', () async {
      final store = InMemoryDeviceSettingsStore();
      await store.putJson(appearanceSettingsKey, {
        'mode': 'light',
        'dayStartMinutes': 420,
        'dayEndMinutes': 1140,
      });

      final c = ProviderContainer(
        overrides: [
          deviceSettingsStoreProvider.overrideWithValue(store),
          appearanceTimeChangesProvider.overrideWith(
            (ref) => const Stream<Object?>.empty(),
          ),
        ],
      );
      addTearDown(c.dispose);

      final seen = <ThemeMode>[];
      final sub = c.listen(
        appearanceProvider,
        (_, next) => seen.add(next),
        fireImmediately: true,
      );
      addTearDown(sub.close);

      await c.read(appearanceProvider.notifier).load();
      expect(c.read(appearanceProvider), ThemeMode.light);
      expect(seen.last, ThemeMode.light);
    });

    test('disposing container mid-flight during async load() does not throw UnmountedRefException', () async {
      final gate = Completer<Map<String, Object?>?>();
      final store = _DelayedDeviceSettingsStore(gate);
      final c = ProviderContainer(
        overrides: [
          deviceSettingsStoreProvider.overrideWithValue(store),
          appearanceTimeChangesProvider.overrideWith(
            (ref) => const Stream<Object?>.empty(),
          ),
        ],
      );

      final sub = c.listen(appearanceProvider, (_, _) {});
      final loadFuture = c.read(appearanceProvider.notifier).load();

      sub.close();
      c.dispose();
      gate.complete({
        'mode': 'light',
        'dayStartMinutes': 420,
        'dayEndMinutes': 1140,
      });

      await expectLater(loadFuture, completes);
    });
  });
}

class _DelayedDeviceSettingsStore implements DeviceSettingsStore {
  _DelayedDeviceSettingsStore(this._firstRead);

  final Completer<Map<String, Object?>?> _firstRead;

  @override
  Stream<Map<String, Object?>?> watchJson(String key) =>
      Stream.fromFuture(_firstRead.future);

  @override
  Future<void> putJson(String key, Map<String, Object?>? value) async {}
}
