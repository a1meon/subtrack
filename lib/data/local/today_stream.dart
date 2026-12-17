import 'dart:async';

import '../../domain/services/clock.dart';
import '../../domain/value_objects/local_date.dart';
import '../../reminders/device_time_zone.dart';
import '../../reminders/local_zone.dart';

/// Emits today's date now, on device time zone changes, and again just after
/// every local midnight in [timeZone] (or process-local time when omitted),
/// so "days left" and alert levels refresh while the app stays open.
///
/// Timer-based on purpose: cancelling must complete immediately. (An
/// `async*` generator parked in `Future.delayed` only finishes cancelling
/// at its next `yield`, which made `watchHome().first` hang until
/// midnight.)
Stream<LocalDate> watchToday(Clock clock, {DeviceTimeZone? timeZone}) {
  late final StreamController<LocalDate> controller;
  Timer? timer;
  StreamSubscription<LocalZone>? zoneSub;
  LocalDate? last;

  void tick() {
    timer?.cancel();
    final now = clock.now();
    final zone = timeZone?.current;
    final today = zone == null
        ? clock.today()
        : LocalDate.fromDateTime(zone.wallClock(now));
    if (today != last) {
      last = today;
      controller.add(today);
    }
    final nextMidnight = zone == null
        ? DateTime(now.year, now.month, now.day + 1)
        : zone.at(today.addDays(1), 0, 0);
    final wait = nextMidnight.difference(now) + const Duration(seconds: 1);
    timer = Timer(wait.isNegative ? const Duration(seconds: 1) : wait, tick);
  }

  controller = StreamController<LocalDate>(
    onListen: () {
      tick();
      if (timeZone != null) {
        zoneSub = timeZone.watch().listen((_) => tick());
      }
    },
    onCancel: () async {
      timer?.cancel();
      await zoneSub?.cancel();
    },
  );
  return controller.stream;
}
