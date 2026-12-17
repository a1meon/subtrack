import '../domain/services/clock.dart';
import '../domain/value_objects/local_date.dart';
import 'device_time_zone.dart';

/// [Clock] whose [today] follows [DeviceTimeZone.current] instead of the
/// Dart VM's process-local zone, so calendar-day calculations update when
/// the OS time zone changes while the app is running (§3.2).
class DeviceClock implements Clock {
  DeviceClock(this._timeZone, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DeviceTimeZone _timeZone;
  final DateTime Function() _now;

  @override
  DateTime now() => _now();

  @override
  LocalDate today() =>
      LocalDate.fromDateTime(_timeZone.current.wallClock(now()));
}
