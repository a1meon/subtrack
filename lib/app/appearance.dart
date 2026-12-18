import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/repositories/device_settings_store.dart';
import 'di.dart';

part 'appearance.g.dart';

/// `--dart-define=APPEARANCE=light|dark|system` forces the appearance
/// (screenshots and demos) and ignores the saved setting.
const _forcedAppearance = String.fromEnvironment('APPEARANCE');

/// [DeviceSettingsStore] key of the appearance setting (§13).
const appearanceSettingsKey = 'appearance';

/// Appearance setting (docs/design/04 §7 外观: 深色 · 浅色 · 跟随系统;
/// V2 extends to 4 modes including scheduled, see docs/architecture.md §13 &
/// §16.13), saved per device in [DeviceSettingsStore] under `appearance` as
/// `{"mode": "dark" | "light" | "system"}`.
///
/// Factory default is [ThemeMode.dark] (Obsidian dark pro theme) when no
/// preference has been saved on this device.
@Riverpod(keepAlive: true)
class Appearance extends _$Appearance {
  @override
  ThemeMode build() {
    final forced = themeModeFromName(_forcedAppearance);
    if (forced != null) return forced;
    final sub = ref
        .watch(deviceSettingsStoreProvider)
        .watchJson(appearanceSettingsKey)
        .listen((json) {
          final saved = themeModeFromName(json?['mode']);
          if (saved != null) state = saved;
        });
    ref.onDispose(sub.cancel);
    return ThemeMode.dark;
  }

  /// Applies the saved setting before the first frame (no theme flash).
  Future<void> load() async {
    if (themeModeFromName(_forcedAppearance) != null) return;
    final json = await _store.watchJson(appearanceSettingsKey).first;
    final saved = themeModeFromName(json?['mode']);
    if (saved != null) state = saved;
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await _store.putJson(appearanceSettingsKey, {'mode': mode.name});
  }

  DeviceSettingsStore get _store => ref.read(deviceSettingsStoreProvider);
}

/// [ThemeMode] from its [ThemeMode.name]; null for anything else.
ThemeMode? themeModeFromName(Object? name) =>
    ThemeMode.values.where((m) => m.name == name).firstOrNull;
