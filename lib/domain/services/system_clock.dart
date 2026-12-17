import '../value_objects/local_date.dart';
import 'clock.dart';

/// [Clock] backed by the device clock.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();

  @override
  LocalDate today() => LocalDate.fromDateTime(now());
}
