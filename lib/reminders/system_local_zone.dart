import '../domain/value_objects/local_date.dart';
import 'local_zone.dart';

/// [LocalZone] using the Dart VM's local time (the process time zone).
///
/// Fallback when the device's IANA zone is unknown (tests, unsupported
/// platforms). Results are local `DateTime`s.
class SystemLocalZone implements LocalZone {
  const SystemLocalZone();

  @override
  String get name => DateTime.now().timeZoneName;

  @override
  DateTime at(LocalDate day, int hour, int minute) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  @override
  DateTime wallClock(DateTime instant) => instant.toLocal();
}
