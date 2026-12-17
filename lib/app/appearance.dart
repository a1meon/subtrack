import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'appearance.g.dart';

/// Initial appearance from `--dart-define=APPEARANCE=light|dark|system`
/// (used for screenshots and demos); defaults to following the system.
const _initialAppearance = String.fromEnvironment(
  'APPEARANCE',
  defaultValue: 'system',
);

/// Appearance setting (docs/design/04 §7 外观: 跟随系统 · 浅色 · 深色).
///
/// Kept in memory for now; persisting it needs local settings storage
/// (B1), which is not available yet.
@Riverpod(keepAlive: true)
class Appearance extends _$Appearance {
  @override
  ThemeMode build() => switch (_initialAppearance) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  void set(ThemeMode mode) => state = mode;
}
