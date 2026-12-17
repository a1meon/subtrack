import 'dart:async';

import '../../domain/services/clock.dart';
import '../../domain/value_objects/local_date.dart';

/// Emits today's date now and again just after every local midnight, so
/// "days left" and alert levels refresh while the app stays open.
Stream<LocalDate> watchToday(Clock clock) async* {
  LocalDate? last;
  while (true) {
    final now = clock.now();
    final today = LocalDate.fromDateTime(now);
    if (today != last) {
      last = today;
      yield today;
    }
    final midnight = DateTime(now.year, now.month, now.day + 1);
    await Future<void>.delayed(
      midnight.difference(now) + const Duration(seconds: 1),
    );
  }
}
