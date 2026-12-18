import 'dart:convert';

import '../../domain/entities/appearance_settings.dart';
import '../../domain/entities/reminder_settings.dart';
import '../repositories/device_settings_store.dart';
import 'app_database.dart';

/// [DeviceSettingsStore] on drift: device-level settings in the local
/// `device_settings` table; never synced (§3.1, §8, §13).
class DriftDeviceSettingsStore implements DeviceSettingsStore {
  DriftDeviceSettingsStore(this._db);

  final AppDatabase _db;

  static const _reminderKey = 'reminder_settings';
  static const _appearanceKey = 'appearance';

  /// Saved appearance settings; defaults to dark (`07:00–19:00`) when unset or
  /// unreadable (§13.2.1).
  Stream<AppearanceSettings> watchAppearanceSettings() =>
      watchJson(_appearanceKey)
          .map(AppearanceSettings.fromJsonOrDefault)
          .distinct();

  Future<AppearanceSettings> appearanceSettings() =>
      watchAppearanceSettings().first;

  Future<void> saveAppearanceSettings(AppearanceSettings settings) =>
      putJson(_appearanceKey, settings.toJson());

  /// Saved reminder settings; defaults (3 and 1 days before, 09:00, paused
  /// subscriptions not reminded) when unset or unreadable. Fields missing
  /// from an older saved value take their defaults.
  Stream<ReminderSettings> watchReminderSettings() =>
      watchJson(_reminderKey).map(_decodeReminderSettings).distinct();

  Future<ReminderSettings> reminderSettings() => watchReminderSettings().first;

  Future<void> saveReminderSettings(ReminderSettings settings) =>
      putJson(_reminderKey, settings.toJson());

  /// Raw JSON value of [key]; null when unset or unreadable.
  @override
  Stream<Map<String, Object?>?> watchJson(String key) =>
      (_db.select(_db.deviceSettings)..where((t) => t.key.equals(key)))
          .watchSingleOrNull()
          .map((row) {
            if (row == null) return null;
            try {
              final decoded = jsonDecode(row.value);
              return decoded is Map<String, Object?> ? decoded : null;
            } on FormatException {
              return null;
            }
          })
          .distinct(_sameJson);

  /// Stores [value] under [key]; null deletes the key (§13).
  @override
  Future<void> putJson(String key, Map<String, Object?>? value) async {
    if (value == null) {
      await (_db.delete(
        _db.deviceSettings,
      )..where((t) => t.key.equals(key))).go();
      return;
    }
    await _db
        .into(_db.deviceSettings)
        .insertOnConflictUpdate(
          DeviceSettingsCompanion.insert(key: key, value: jsonEncode(value)),
        );
  }

  static ReminderSettings _decodeReminderSettings(Map<String, Object?>? json) {
    if (json == null) return const ReminderSettings();
    try {
      return ReminderSettings.fromJson(json);
    } on Object {
      return const ReminderSettings();
    }
  }

  static bool _sameJson(Map<String, Object?>? a, Map<String, Object?>? b) =>
      jsonEncode(a) == jsonEncode(b);
}
