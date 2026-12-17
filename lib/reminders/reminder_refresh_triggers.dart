import 'dart:async';

import '../shared/app_logger.dart';

/// Debounced reminder refresh for app resume and system time zone / clock
/// changes (§8). Fed by [trigger] (resume, the polling fallback) and the
/// native [_timeChanges] stream.
///
/// Every trigger restarts a [debounce] timer, so a burst (a zone change
/// usually arrives as time zone + clock + significant-time events, often
/// together with a resume) results in one refresh. A refresh:
///
/// 1. [refreshTimeZone]: re-read the OS time zone, so the plan uses the new
///    zone's local dates and times;
/// 2. [beforeReschedule]: e.g. roll overdue subscriptions forward, because
///    "today" may have changed;
/// 3. [reschedule]: cancel everything and schedule the new plan.
///
/// Refreshes never overlap; triggers that arrive while one runs cause one
/// more refresh afterwards.
class ReminderRefreshTriggers {
  ReminderRefreshTriggers({
    required this._timeChanges,
    required this._refreshTimeZone,
    required this._beforeReschedule,
    required this._reschedule,
    this.debounce = const Duration(milliseconds: 300),
  });

  final Stream<Object?> _timeChanges;
  final Future<void> Function() _refreshTimeZone;
  final Future<void> Function() _beforeReschedule;
  final Future<void> Function() _reschedule;
  final Duration debounce;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  Timer? _timer;
  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;
  bool _started = false;

  /// Starts listening; safe to call once.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _subscriptions.add(
      _timeChanges.listen(
        (e) => trigger('time change $e'),
        onError: (Object e) => appLogger.w('Time change events failed: $e'),
      ),
    );
  }

  /// Requests a refresh after [debounce] (restarts the timer).
  void trigger(String reason) {
    if (_disposed) return;
    appLogger.d('Reminder refresh requested: $reason');
    _timer?.cancel();
    _timer = Timer(debounce, _fire);
  }

  void _fire() {
    if (_running != null) {
      _again = true;
      return;
    }
    _running = _refresh().whenComplete(() {
      _running = null;
      if (_again && !_disposed) {
        _again = false;
        _fire();
      }
    });
  }

  Future<void> _refresh() async {
    try {
      await _refreshTimeZone();
      await _beforeReschedule();
      await _reschedule();
    } on Object catch (e) {
      appLogger.e('Refreshing reminders failed: $e');
    }
  }

  /// Waits for a refresh in progress (tests).
  Future<void> get idle async {
    while (_running != null) {
      await _running;
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _timer?.cancel();
    for (final s in _subscriptions) {
      await s.cancel();
    }
    _subscriptions.clear();
  }
}
