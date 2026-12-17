import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/appearance.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_device_settings_store.dart';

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
    expect(first.read(appearanceProvider), ThemeMode.system);
    await first.read(appearanceProvider.notifier).set(ThemeMode.dark);
    expect(await store.watchJson(appearanceSettingsKey).first, {
      'mode': 'dark',
    });
    first.dispose();

    final second = launch();
    await second.read(appearanceProvider.notifier).load();
    expect(second.read(appearanceProvider), ThemeMode.dark);
  });

  test('a later change in the store is picked up', () async {
    final store = InMemoryDeviceSettingsStore();
    final c = ProviderContainer(
      overrides: [deviceSettingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    final sub = c.listen(appearanceProvider, (_, _) {});
    addTearDown(sub.close);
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
    expect(themeModeFromName('system'), ThemeMode.system);
    expect(themeModeFromName(null), isNull);
    expect(themeModeFromName(3), isNull);
  });

  testWidgets('settings page writes the appearance to the device store', (
    tester,
  ) async {
    final c = await pumpApp(tester, location: '/settings');
    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();
    expect(c.read(appearanceProvider), ThemeMode.dark);
    expect(
      await c.read(deviceSettingsStoreProvider).watchJson('appearance').first,
      {'mode': 'dark'},
    );
  });
}
