import 'package:freezed_annotation/freezed_annotation.dart';

part 'reminder_settings.freezed.dart';
part 'reminder_settings.g.dart';

/// Device-level reminder settings, stored locally and never synced (§8).
@freezed
abstract class ReminderSettings with _$ReminderSettings {
  const factory ReminderSettings({
    /// Days before due; 0 = due day. Default: 3 and 1 days before.
    @Default(<int>[3, 1]) List<int> offsets,

    /// Local time of day, default 09:00.
    @Default(9) int hour,
    @Default(0) int minute,

    /// Paused subscriptions are not reminded (default on). Subscriptions
    /// with auto-renew off are still reminded (§16.9).
    @Default(true) bool skipPaused,
  }) = _ReminderSettings;

  factory ReminderSettings.fromJson(Map<String, Object?> json) =>
      _$ReminderSettingsFromJson(json);
}
