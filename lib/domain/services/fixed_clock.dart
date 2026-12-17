import '../value_objects/local_date.dart';
import 'clock.dart';

/// [Clock] frozen at [fixedNow]; for tests and previews.
class FixedClock implements Clock {
  const FixedClock(this.fixedNow);

  final DateTime fixedNow;

  @override
  DateTime now() => fixedNow;

  @override
  LocalDate today() => LocalDate.fromDateTime(fixedNow);
}
