import '../domain/value_objects/local_date.dart';

/// Wall-clock rules of the time zone reminders are placed in.
///
/// Due dates have no time zone (§3.2); a reminder fires at the user's
/// hour:minute in the device's *current* zone, so the planner asks the
/// zone for the instant instead of using `DateTime(...)` directly. That
/// keeps planning deterministic in tests (any IANA zone, DST included) and
/// lets a time zone change be applied by re-planning with the new zone.
abstract interface class LocalZone {
  /// IANA identifier (e.g. `Asia/Shanghai`) or a descriptive name.
  String get name;

  /// The instant the wall clock in this zone shows [hour]:[minute] on
  /// [day]. A time skipped by a DST jump resolves to the same wall-clock
  /// distance after the jump (02:30 → 03:30); a repeated time resolves to
  /// its first occurrence.
  DateTime at(LocalDate day, int hour, int minute);

  /// The wall-clock reading of [instant] in this zone. Only the
  /// year…minute fields are meaningful.
  DateTime wallClock(DateTime instant);
}
