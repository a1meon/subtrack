import 'dart:async';

/// Detects, while the app runs, that the device time zone changed or the
/// wall clock jumped (manual time change, NTP correction), so reminders can
/// be rescheduled (§8: notifications follow the device's current zone).
///
/// Polls every [interval]: compares the zone offset/name with the last
/// check, and how far the wall clock moved with how much monotonic time
/// passed. Flutter exposes no time-zone notification, and polling is cheap.
class TimeChangeWatcher {
  TimeChangeWatcher({
    required this._onChange,
    this._interval = const Duration(minutes: 1),
    this._tolerance = const Duration(minutes: 2),
    DateTime Function()? now,
    Duration Function()? elapsed,
  }) : _now = now ?? DateTime.now,
       _elapsed = elapsed ?? (Stopwatch()..start()).elapsedGetter;

  final void Function() _onChange;
  final Duration _interval;
  final Duration _tolerance;
  final DateTime Function() _now;
  final Duration Function() _elapsed;

  Timer? _timer;
  late DateTime _lastWall;
  late Duration _lastElapsed;
  late Duration _lastOffset;
  late String _lastZone;

  void start() {
    resetBaseline();
    _timer ??= Timer.periodic(_interval, (_) => check());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Takes the current time as the reference (e.g. after the app resumes
  /// and has rescheduled anyway).
  void resetBaseline() {
    final now = _now();
    _lastWall = now;
    _lastElapsed = _elapsed();
    _lastOffset = now.timeZoneOffset;
    _lastZone = now.timeZoneName;
  }

  /// Compares with the baseline; calls the callback and resets the baseline
  /// when the zone changed or the clock jumped. Returns whether it fired.
  bool check() {
    final now = _now();
    final elapsed = _elapsed();
    final wallDelta = now.difference(_lastWall);
    final monoDelta = elapsed - _lastElapsed;
    final drift = (wallDelta - monoDelta).abs();
    final changed =
        now.timeZoneOffset != _lastOffset ||
        now.timeZoneName != _lastZone ||
        drift > _tolerance;
    if (changed) {
      resetBaseline();
      _onChange();
    } else {
      _lastWall = now;
      _lastElapsed = elapsed;
    }
    return changed;
  }
}

extension on Stopwatch {
  Duration Function() get elapsedGetter =>
      () => elapsed;
}
