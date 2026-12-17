import 'dart:convert';


import '../../domain/entities/reminder_settings.dart';
import 'app_database.dart';

/// Device-level settings in the local `device_settings` table; never
/// synced (§3.1, §8).
class DeviceSettingsStore {
  DeviceSettingsStore(this._db);

  final AppDatabase _db;

  static const _reminderKey = 'reminder_settings';

  Stream<ReminderSettings> watchReminderSettings() =>
      watchJson(_reminderKey).map(
        (json) => json == null
            ? const ReminderSettings()
            : ReminderSettings.fromJson(json),
      );

  Future<ReminderSettings> reminderSettings() => watchReminderSettings().first;

  Future<void> saveReminderSettings(ReminderSettings settings) =>
      putJson(_reminderKey, settings.toJson());

  /// Raw JSON value of [key]; null when unset or unreadable.
  Stream<Map<String, Object?>?> watchJson(String key) =>
      (_db.select(_db.deviceSettings)..where((t) => t.key.equals(key)))
          .watchSingleOrNull()
          .map((row) {
            if (row == null) return null;
            try {
              return jsonDecode(row.value) as Map<String, Object?>;
            } on FormatException {
              return null;
            }
          })
          .distinct(_sameJson);

  /// Stores [value] under [key]; null deletes the key (§13).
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

  static bool _sameJson(Map<String, Object?>? a, Map<String, Object?>? b) =>
      jsonEncode(a) == jsonEncode(b);
}
