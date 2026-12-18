import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/appearance.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/window_appearance.dart';
import 'package:subtrack/data/local/drift_device_settings_store.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_device_settings_store.dart';

import '../data/local/local_test_env.dart';
import '../helpers/pump_app.dart';

void main() {
  test('the choice is saved and restored after a restart', () async {
    // One store outlives both containers, like the device database.
    final store = InMemoryDeviceSettingsStore();
    ProviderContainer launch() {
      final c = ProviderContainer(
        overrides: [deviceSettingsStoreProvider.overrideWithValue(store)],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = launch();
    await first.read(appearanceProvider.notifier).load();
    expect(first.read(appearanceProvider), ThemeMode.dark);
    await first.read(appearanceProvider.notifier).set(ThemeMode.light);
    expect(await store.watchJson(appearanceSettingsKey).first, {
      'mode': 'light',
    });
    first.dispose();

    final second = launch();
    await second.read(appearanceProvider.notifier).load();
    expect(second.read(appearanceProvider), ThemeMode.light);

    await second.read(appearanceProvider.notifier).set(ThemeMode.system);
    expect(await store.watchJson(appearanceSettingsKey).first, {
      'mode': 'system',
    });
    second.dispose();

    final third = launch();
    await third.read(appearanceProvider.notifier).load();
    expect(third.read(appearanceProvider), ThemeMode.system);
  });

  test('a later change in the store is picked up', () async {
    final store = InMemoryDeviceSettingsStore();
    final c = ProviderContainer(
      overrides: [deviceSettingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    final sub = c.listen(appearanceProvider, (_, _) {});
    addTearDown(sub.close);
    expect(c.read(appearanceProvider), ThemeMode.dark);
    await store.putJson(appearanceSettingsKey, {'mode': 'light'});
    await pumpEventQueue();
    expect(c.read(appearanceProvider), ThemeMode.light);
    // Unknown values are ignored.
    await store.putJson(appearanceSettingsKey, {'mode': 'sepia'});
    await pumpEventQueue();
    expect(c.read(appearanceProvider), ThemeMode.light);
  });

  test('themeModeFromName', () {
    expect(themeModeFromName('dark'), ThemeMode.dark);
    expect(themeModeFromName('light'), ThemeMode.light);
    expect(themeModeFromName('system'), ThemeMode.system);
    expect(themeModeFromName(null), isNull);
    expect(themeModeFromName(3), isNull);
  });

  testWidgets('settings page writes the appearance to the device store', (
    tester,
  ) async {
    final c = await pumpApp(tester, location: '/settings');
    expect(c.read(appearanceProvider), ThemeMode.dark);
    await tester.tap(find.text('浅色'));
    await tester.pumpAndSettle();
    expect(c.read(appearanceProvider), ThemeMode.light);
    expect(
      await c.read(deviceSettingsStoreProvider).watchJson('appearance').first,
      {'mode': 'light'},
    );
    await tester.tap(find.text('跟随系统'));
    await tester.pumpAndSettle();
    expect(c.read(appearanceProvider), ThemeMode.system);
    expect(
      await c.read(deviceSettingsStoreProvider).watchJson('appearance').first,
      {'mode': 'system'},
    );
  });

  test(
    'appearance persists in DriftDeviceSettingsStore across restarts',
    () async {
      final env = LocalTestEnv();
      addTearDown(env.dispose);
      final store = DriftDeviceSettingsStore(env.db);

      final first = ProviderContainer(
        overrides: [deviceSettingsStoreProvider.overrideWithValue(store)],
      );
      await first.read(appearanceProvider.notifier).load();
      expect(first.read(appearanceProvider), ThemeMode.dark);
      await first.read(appearanceProvider.notifier).set(ThemeMode.light);
      first.dispose();

      final second = ProviderContainer(
        overrides: [deviceSettingsStoreProvider.overrideWithValue(store)],
      );
      await second.read(appearanceProvider.notifier).load();
      expect(second.read(appearanceProvider), ThemeMode.light);
      await second.read(appearanceProvider.notifier).set(ThemeMode.system);
      second.dispose();

      final third = ProviderContainer(
        overrides: [deviceSettingsStoreProvider.overrideWithValue(store)],
      );
      addTearDown(third.dispose);
      await third.read(appearanceProvider.notifier).load();
      expect(third.read(appearanceProvider), ThemeMode.system);
    },
  );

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

    await syncWindowAppearance(ThemeMode.dark, platform: TargetPlatform.macOS);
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
}
