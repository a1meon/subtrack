/// Device-level key/value settings (appearance, global reminder settings
/// …), stored on this device only and never synced (docs/architecture.md
/// §13).
abstract interface class DeviceSettingsStore {
  /// The JSON value of [key]; emits null when unset.
  Stream<Map<String, Object?>?> watchJson(String key);

  /// Stores [value] under [key]; null deletes the key.
  Future<void> putJson(String key, Map<String, Object?>? value);
}
