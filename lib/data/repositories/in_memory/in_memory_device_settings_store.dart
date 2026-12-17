import 'dart:async';
import 'dart:convert';

import '../device_settings_store.dart';

/// Fake [DeviceSettingsStore]: values live in memory and reset on launch.
class InMemoryDeviceSettingsStore implements DeviceSettingsStore {
  InMemoryDeviceSettingsStore([Map<String, Map<String, Object?>>? initial])
    : _values = {...?initial};

  final Map<String, Map<String, Object?>> _values;
  final StreamController<String> _changes = StreamController.broadcast();

  @override
  Stream<Map<String, Object?>?> watchJson(String key) async* {
    yield _copy(_values[key]);
    await for (final changed in _changes.stream) {
      if (changed == key) yield _copy(_values[key]);
    }
  }

  @override
  Future<void> putJson(String key, Map<String, Object?>? value) async {
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = _copy(value)!;
    }
    _changes.add(key);
  }

  /// Deep copy through JSON, like a real store would round-trip it.
  static Map<String, Object?>? _copy(Map<String, Object?>? v) =>
      v == null ? null : jsonDecode(jsonEncode(v)) as Map<String, Object?>;

  Future<void> dispose() => _changes.close();
}
