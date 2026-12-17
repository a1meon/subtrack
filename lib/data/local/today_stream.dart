import 'dart:async';

import '../../domain/services/clock.dart';
import '../../domain/value_objects/local_date.dart';

/// Emits today's date now and again just after every local midnight, so
/// "days left" and alert levels refresh while the app stays open.
///
/// Timer-based on purpose: cancelling must complete immediately. (An
/// `async*` generator parked in `Future.delayed` only finishes cancelling
/// at its next `yield`, which made `watchHome().first` hang until
/// midnight.)
Stream<LocalDate> watchToday(Clock clock) {
  late final StreamController<LocalDate> controller;
  Timer? timer;
  LocalDate? last;

  void tick() {
    final now = clock.now();
    final today = LocalDate.fromDateTime(now);
    if (today != last) {
      last = today;
      controller.add(today);
    }
    final midnight = DateTime(now.year, now.month, now.day + 1);
    timer = Timer(midnight.difference(now) + const Duration(seconds: 1), tick);
  }

  controller = StreamController<LocalDate>(
    onListen: tick,
    onCancel: () => timer?.cancel(),
  );
  return controller.stream;
}
