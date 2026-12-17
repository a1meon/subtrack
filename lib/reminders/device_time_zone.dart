import 'dart:async';

import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../shared/app_logger.dart';
import 'local_zone.dart';
import 'system_local_zone.dart';
import 'tz_local_zone.dart';

/// The device's current time zone for placing reminders.
///
/// [refresh] asks the OS for its IANA identifier (`TimeZone.current` on
/// iOS/macOS) and switches to the matching `timezone` rules; it is called
/// at launch and after every time zone / clock change event. Unknown or
/// unavailable identifiers fall back to [SystemLocalZone].
class DeviceTimeZone {
  DeviceTimeZone({
    required Future<String?> Function() readIdentifier,
    LocalZone fallback = const SystemLocalZone(),
  }) : _read = readIdentifier,
       _fallback = fallback,
       _current = fallback;

  /// Always the process-local zone; never changes (tests, other platforms).
  DeviceTimeZone.system() : this(readIdentifier: () async => null);

  final Future<String?> Function() _read;
  final LocalZone _fallback;
  LocalZone _current;
  final _changes = StreamController<LocalZone>.broadcast();

  static bool _databaseLoaded = false;

  LocalZone get current => _current;

  /// [current] now and after every change.
  Stream<LocalZone> watch() async* {
    yield _current;
    yield* _changes.stream;
  }

  /// Re-reads the OS zone; returns true when it changed.
  Future<bool> refresh() async {
    final next = await _resolve();
    if (_changes.isClosed) return false;
    if (next.name == _current.name &&
        next.runtimeType == _current.runtimeType) {
      return false;
    }
    appLogger.i('Reminder time zone: ${_current.name} → ${next.name}');
    _current = next;
    _changes.add(next);
    return true;
  }

  Future<LocalZone> _resolve() async {
    try {
      final id = await _read();
      if (id == null || id.isEmpty) return _fallback;
      if (!_databaseLoaded) {
        tz_data.initializeTimeZones();
        _databaseLoaded = true;
      }
      return TzLocalZone(tz.getLocation(id));
    } on Object catch (e) {
      appLogger.w('Unknown device time zone, using process local time: $e');
      return _fallback;
    }
  }

  Future<void> dispose() => _changes.close();
}
