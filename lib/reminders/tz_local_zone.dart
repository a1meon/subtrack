import 'package:timezone/timezone.dart' as tz;

import '../domain/value_objects/local_date.dart';
import 'local_zone.dart';

/// [LocalZone] backed by the `timezone` database (IANA rules, DST).
///
/// [at] returns a [tz.TZDateTime] in [location], so both the absolute
/// instant (scheduling, ordering) and the wall-clock fields (`year`…`minute`,
/// used by the settings UI) match [location].
class TzLocalZone implements LocalZone {
  const TzLocalZone(this.location);

  final tz.Location location;

  @override
  String get name => location.name;

  @override
  DateTime at(LocalDate day, int hour, int minute) =>
      tz.TZDateTime(location, day.year, day.month, day.day, hour, minute);

  @override
  DateTime wallClock(DateTime instant) {
    final t = tz.TZDateTime.from(instant, location);
    return DateTime.utc(t.year, t.month, t.day, t.hour, t.minute, t.second);
  }
}
