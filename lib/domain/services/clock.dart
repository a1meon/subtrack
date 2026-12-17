import '../value_objects/local_date.dart';

/// Source of "now"; inject it so tests can pin "today" (§12).
abstract interface class Clock {
  DateTime now();

  /// Today's calendar date in the device's time zone.
  LocalDate today();
}
