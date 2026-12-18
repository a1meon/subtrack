import 'package:freezed_annotation/freezed_annotation.dart';

part 'appearance_settings.freezed.dart';

/// Default start of daytime light window: 07:00 (420 minutes since midnight).
const int defaultAppearanceDayStartMinutes = 420;

/// Default end of daytime light window: 19:00 (1140 minutes since midnight).
const int defaultAppearanceDayEndMinutes = 1140;

/// Total minutes in one 24-hour calendar day.
const int minutesPerDay = 1440;

/// V2.1 appearance modes (docs/architecture.md §13.2.1, §16.13).
///
/// Factory default is [AppAppearanceMode.system] (follows OS appearance).
enum AppAppearanceMode { system, light, dark, scheduled }

/// Parses [AppAppearanceMode] from its wire name (`dark` | `light` | `system` |
/// `scheduled`), or `null` for anything else.
AppAppearanceMode? appearanceModeFromName(Object? name) {
  if (name is! String) return null;
  for (final mode in AppAppearanceMode.values) {
    if (mode.name == name) return mode;
  }
  return null;
}

/// Device-level appearance configuration persisted in `device_settings` under
/// key `'appearance'` (never synced, docs/architecture.md §13.2.1).
///
/// JSON schema:
/// `{"mode": "dark"|"light"|"system"|"scheduled", "dayStartMinutes": 420, "dayEndMinutes": 1140}`
@freezed
abstract class AppearanceSettings with _$AppearanceSettings {
  @Assert(
    'dayStartMinutes >= 0 && dayStartMinutes < minutesPerDay',
    'dayStartMinutes must be in 0..1439',
  )
  @Assert(
    'dayEndMinutes >= 0 && dayEndMinutes < minutesPerDay',
    'dayEndMinutes must be in 0..1439',
  )
  const factory AppearanceSettings({
    @Default(AppAppearanceMode.system) AppAppearanceMode mode,
    @Default(defaultAppearanceDayStartMinutes) int dayStartMinutes,
    @Default(defaultAppearanceDayEndMinutes) int dayEndMinutes,
  }) = _AppearanceSettings;

  const AppearanceSettings._();

  /// Decodes [json] safely; missing, invalid, or corrupted fields fall back
  /// to factory defaults (`system`, `07:00–19:00`).
  static AppearanceSettings fromJsonOrDefault(Map<String, Object?>? json) {
    if (json == null) return const AppearanceSettings();
    final mode =
        appearanceModeFromName(json['mode']) ?? AppAppearanceMode.system;
    final start = _validMinute(
      json['dayStartMinutes'],
      defaultAppearanceDayStartMinutes,
    );
    final end = _validMinute(
      json['dayEndMinutes'],
      defaultAppearanceDayEndMinutes,
    );
    return AppearanceSettings(
      mode: mode,
      dayStartMinutes: start,
      dayEndMinutes: end,
    );
  }

  /// Canonical V2 persistence JSON (§13.2.1).
  Map<String, Object?> toJson() => {
    'mode': mode.name,
    'dayStartMinutes': dayStartMinutes,
    'dayEndMinutes': dayEndMinutes,
  };

  /// Returns `true` when [minuteOfDay] (`0..1439`) falls inside the configured
  /// daytime light window `[dayStartMinutes, dayEndMinutes)`.
  ///
  /// Supports both regular daytime ranges (`420..1140`, i.e. 07:00–19:00) and
  /// cross-midnight ranges (e.g. `1320..360`, i.e. 22:00–06:00). Equal start
  /// and end represents a zero-length daytime window (always dark).
  bool isDaytimeAtMinute(int minuteOfDay) {
    if (minuteOfDay < 0 || minuteOfDay >= minutesPerDay) {
      throw RangeError.range(minuteOfDay, 0, minutesPerDay - 1, 'minuteOfDay');
    }
    if (dayStartMinutes == dayEndMinutes) return false;
    if (dayStartMinutes < dayEndMinutes) {
      return minuteOfDay >= dayStartMinutes && minuteOfDay < dayEndMinutes;
    }
    // Cross-midnight window: e.g. 22:00..06:00.
    return minuteOfDay >= dayStartMinutes || minuteOfDay < dayEndMinutes;
  }

  static int _validMinute(Object? raw, int fallback) {
    if (raw is int && raw >= 0 && raw < minutesPerDay) return raw;
    return fallback;
  }
}
