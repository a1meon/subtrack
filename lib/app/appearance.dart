import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:system_time_events/system_time_events.dart';

import '../data/repositories/device_settings_store.dart';
import '../domain/entities/appearance_settings.dart';
import '../domain/value_objects/local_date.dart';
import '../reminders/local_zone.dart';
import '../reminders/system_local_zone.dart';
import 'di.dart';

part 'appearance.g.dart';

/// `--dart-define=APPEARANCE=light|dark|system` forces the appearance
/// (screenshots and demos) and ignores the saved setting.
const _forcedAppearance = String.fromEnvironment('APPEARANCE');

/// [DeviceSettingsStore] key of the appearance setting (§13.2.1).
const appearanceSettingsKey = 'appearance';

/// Native system clock / time-zone change stream used by scheduled appearance
/// switching (overridable in tests).
@Riverpod(keepAlive: true)
Stream<Object?> appearanceTimeChanges(Ref ref) {
  if (ref.watch(useFakeDataProvider)) {
    return const Stream<Object?>.empty();
  }
  return const SystemTimeEvents().changes;
}

/// Resolves [settings] at instant [now] in [zone] (defaults to device local
/// wall clock) into a Flutter [ThemeMode].
ThemeMode resolveAppearanceThemeMode(
  AppearanceSettings settings,
  DateTime now, {
  LocalZone? zone,
}) => switch (settings.mode) {
  AppAppearanceMode.dark => ThemeMode.dark,
  AppAppearanceMode.light => ThemeMode.light,
  AppAppearanceMode.system => ThemeMode.system,
  AppAppearanceMode.scheduled => _resolveScheduled(settings, now, zone: zone),
};

ThemeMode _resolveScheduled(
  AppearanceSettings settings,
  DateTime now, {
  LocalZone? zone,
}) {
  final wall = zone != null ? zone.wallClock(now) : now.toLocal();
  final minuteOfDay = wall.hour * 60 + wall.minute;
  return settings.isDaytimeAtMinute(minuteOfDay)
      ? ThemeMode.light
      : ThemeMode.dark;
}

/// Returns the next instant strictly after [now] when [settings] flips between
/// light and dark in `scheduled` mode, or `null` when not scheduled or when
/// start == end (degenerate always-dark window).
DateTime? nextAppearanceTransition(
  AppearanceSettings settings,
  DateTime now, {
  LocalZone? zone,
}) {
  if (settings.mode != AppAppearanceMode.scheduled) return null;
  if (settings.dayStartMinutes == settings.dayEndMinutes) return null;

  final activeZone = zone ?? const SystemLocalZone();
  final wall = activeZone.wallClock(now);
  final today = LocalDate.fromDateTime(wall);
  final candidates = <DateTime>[];

  for (final dayOffset in const [0, 1]) {
    final day = today.addDays(dayOffset);
    for (final minute in [settings.dayStartMinutes, settings.dayEndMinutes]) {
      final instant = activeZone.at(day, minute ~/ 60, minute % 60);
      if (instant.isAfter(now)) {
        candidates.add(instant);
      }
    }
  }
  if (candidates.isEmpty) return null;
  candidates.sort();
  return candidates.first;
}

/// Device-level 4-mode appearance settings provider (docs/architecture.md
/// §13.2.1, §16.13): `system` (default) | `light` | `dark` | `scheduled`,
/// persisted only in [DeviceSettingsStore] under `'appearance'`.
@Riverpod(keepAlive: true)
class AppearanceSettingsController extends _$AppearanceSettingsController {
  @override
  AppearanceSettings build() {
    final sub = ref
        .watch(deviceSettingsStoreProvider)
        .watchJson(appearanceSettingsKey)
        .listen((json) {
          if (!ref.mounted) return;
          state = AppearanceSettings.fromJsonOrDefault(json);
        });
    ref.onDispose(sub.cancel);
    return const AppearanceSettings();
  }

  /// Hydrates the persisted setting before the first frame (no theme flash).
  Future<void> load() async {
    if (!ref.mounted) return;
    final json = await _store.watchJson(appearanceSettingsKey).first;
    if (!ref.mounted) return;
    state = AppearanceSettings.fromJsonOrDefault(json);
  }

  /// Updates the appearance mode while keeping the configured daytime window.
  Future<void> setMode(AppAppearanceMode mode) =>
      update(state.copyWith(mode: mode));

  /// Updates the daytime light window (`dayStartMinutes`, `dayEndMinutes` in
  /// `0..1439`). Switches mode to [AppAppearanceMode.scheduled] when
  /// [activateScheduled] is true (default).
  Future<void> setSchedule({
    required int dayStartMinutes,
    required int dayEndMinutes,
    bool activateScheduled = true,
  }) {
    if (dayStartMinutes < 0 || dayStartMinutes >= minutesPerDay) {
      throw RangeError.range(
        dayStartMinutes,
        0,
        minutesPerDay - 1,
        'dayStartMinutes',
      );
    }
    if (dayEndMinutes < 0 || dayEndMinutes >= minutesPerDay) {
      throw RangeError.range(
        dayEndMinutes,
        0,
        minutesPerDay - 1,
        'dayEndMinutes',
      );
    }
    return update(
      state.copyWith(
        mode: activateScheduled ? AppAppearanceMode.scheduled : state.mode,
        dayStartMinutes: dayStartMinutes,
        dayEndMinutes: dayEndMinutes,
      ),
    );
  }

  /// Replaces and persists the full [AppearanceSettings].
  Future<void> update(AppearanceSettings settings) async {
    state = settings;
    await _store.putJson(appearanceSettingsKey, settings.toJson());
  }

  DeviceSettingsStore get _store => ref.read(deviceSettingsStoreProvider);
}

/// Effective Flutter [ThemeMode] watched by `SubTrackApp`
/// (docs/architecture.md §13.2.1, §16.13).
///
/// Factory default is [ThemeMode.system] (follows OS appearance). In
/// [AppAppearanceMode.scheduled] mode, automatically recalculates on
/// `DeviceTimeZone` updates, OS time/timezone change events, and the next
/// scheduled boundary (`dayStartMinutes` / `dayEndMinutes`).
@Riverpod(keepAlive: true)
class Appearance extends _$Appearance {
  Timer? _boundaryTimer;

  @override
  ThemeMode build() {
    final forced = themeModeFromName(_forcedAppearance);
    if (forced != null) return forced;

    final settings = ref.watch(appearanceSettingsControllerProvider);
    final clock = ref.watch(clockProvider);
    final timeZone = ref.watch(deviceTimeZoneProvider);

    final tzSub = timeZone.watch().listen((_) => _recompute());
    ref.listen(appearanceTimeChangesProvider, (_, _) => _recompute());

    ref.onDispose(() {
      _boundaryTimer?.cancel();
      _boundaryTimer = null;
      unawaited(tzSub.cancel());
    });

    final now = clock.now();
    _scheduleBoundary(settings, now, timeZone.current);
    return resolveAppearanceThemeMode(settings, now, zone: timeZone.current);
  }

  /// Applies the saved setting before the first frame (no theme flash).
  Future<void> load() async {
    if (!ref.mounted) return;
    if (themeModeFromName(_forcedAppearance) != null) return;
    await ref.read(appearanceSettingsControllerProvider.notifier).load();
    if (!ref.mounted) return;
    _recompute();
  }

  /// Backward-compatible setter for 3-mode callers (`dark` / `light` / `system`).
  Future<void> set(ThemeMode mode) async {
    final mapped = switch (mode) {
      ThemeMode.dark => AppAppearanceMode.dark,
      ThemeMode.light => AppAppearanceMode.light,
      ThemeMode.system => AppAppearanceMode.system,
    };
    await ref
        .read(appearanceSettingsControllerProvider.notifier)
        .setMode(mapped);
  }

  /// Sets any of the 4 V2 [AppAppearanceMode] values.
  Future<void> setMode(AppAppearanceMode mode) =>
      ref.read(appearanceSettingsControllerProvider.notifier).setMode(mode);

  /// Updates the scheduled daytime window (`dayStartMinutes`..`dayEndMinutes`).
  Future<void> setSchedule({
    required int dayStartMinutes,
    required int dayEndMinutes,
    bool activateScheduled = true,
  }) => ref
      .read(appearanceSettingsControllerProvider.notifier)
      .setSchedule(
        dayStartMinutes: dayStartMinutes,
        dayEndMinutes: dayEndMinutes,
        activateScheduled: activateScheduled,
      );

  /// Forces immediate re-evaluation (e.g. after clock/timezone change).
  void refresh() => _recompute();

  void _recompute() {
    if (!ref.mounted) return;
    if (themeModeFromName(_forcedAppearance) != null) return;
    final settings = ref.read(appearanceSettingsControllerProvider);
    final now = ref.read(clockProvider).now();
    final zone = ref.read(deviceTimeZoneProvider).current;
    _scheduleBoundary(settings, now, zone);
    state = resolveAppearanceThemeMode(settings, now, zone: zone);
  }

  void _scheduleBoundary(
    AppearanceSettings settings,
    DateTime now,
    LocalZone zone,
  ) {
    _boundaryTimer?.cancel();
    _boundaryTimer = null;
    final next = nextAppearanceTransition(settings, now, zone: zone);
    if (next == null) return;
    final delay = next.difference(now);
    // Add a small 50ms cushion so wallClock(clock.now()) has definitely
    // crossed the boundary when the timer fires.
    final safeDelay = delay.isNegative
        ? const Duration(milliseconds: 50)
        : delay + const Duration(milliseconds: 50);
    _boundaryTimer = Timer(safeDelay, _recompute);
  }
}

/// [ThemeMode] from its [ThemeMode.name]; null for anything else.
ThemeMode? themeModeFromName(Object? name) =>
    ThemeMode.values.where((m) => m.name == name).firstOrNull;
