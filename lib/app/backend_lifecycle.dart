import 'dart:async';

import 'package:flutter/widgets.dart';

import '../reminders/reminder_refresh_triggers.dart';
import '../reminders/time_change_watcher.dart';
import '../shared/app_logger.dart';

/// Back-end housekeeping (§3.2, §5, §8):
///
/// - launch: read the device time zone, roll overdue subscriptions forward,
///   purge old soft deletes, start the reminder scheduler (which schedules
///   once);
/// - every return to the foreground, every native time zone / clock change
///   event (iOS/macOS, `system_time_events`) and every zone change or clock
///   jump seen by the polling fallback ([TimeChangeWatcher]): re-read the
///   time zone, roll forward again and reschedule all reminders. These
///   triggers are debounced together ([ReminderRefreshTriggers]), so a burst
///   reschedules once.
class BackendLifecycle {
  BackendLifecycle({
    required this._rollOverdue,
    required this._purgeDeleted,
    required this._startReminders,
    required this._rescheduleAll,
    Future<void> Function()? refreshTimeZone,
    Stream<Object?>? systemTimeChanges,
    TimeChangeWatcher Function(void Function() onChange)? watcher,
    this._debounce = const Duration(milliseconds: 300),
  }) : _refreshTimeZone = refreshTimeZone ?? (() async {}),
       _systemTimeChanges = systemTimeChanges ?? const Stream.empty(),
       _makeWatcher =
           watcher ?? ((onChange) => TimeChangeWatcher(onChange: onChange));

  final Future<void> Function() _rollOverdue;
  final Future<void> Function() _purgeDeleted;
  final Future<void> Function() _startReminders;
  final Future<void> Function() _rescheduleAll;
  final Future<void> Function() _refreshTimeZone;
  final Stream<Object?> _systemTimeChanges;
  final TimeChangeWatcher Function(void Function() onChange) _makeWatcher;
  final Duration _debounce;

  AppLifecycleListener? _listener;
  TimeChangeWatcher? _watcher;
  ReminderRefreshTriggers? _triggers;

  Future<void> start() async {
    _triggers = ReminderRefreshTriggers(
      timeChanges: _systemTimeChanges,
      refreshTimeZone: _refreshTimeZone,
      beforeReschedule: () async {
        // This refresh covers whatever the poll would see next.
        _watcher?.resetBaseline();
        await _rollOverdue();
      },
      reschedule: _rescheduleAll,
      debounce: _debounce,
    )..start();
    _listener = AppLifecycleListener(onResume: onResumed);
    _watcher = _makeWatcher(() => _triggers?.trigger('clock poll'))..start();
    await _guard(() async {
      await _refreshTimeZone();
      await _rollOverdue();
      await _purgeDeleted();
      await _startReminders();
    });
  }

  /// Back in the foreground: refresh (debounced with other triggers).
  @visibleForTesting
  void onResumed() => _triggers?.trigger('resume');

  /// Re-read the zone, roll overdue subscriptions forward and reschedule
  /// all reminders now (not debounced).
  Future<void> refresh() => _guard(() async {
    await _refreshTimeZone();
    await _rollOverdue();
    await _rescheduleAll();
  });

  /// Completes when no debounced refresh is running (tests).
  @visibleForTesting
  Future<void> get idle => _triggers?.idle ?? Future.value();

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on Object catch (e) {
      appLogger.e('Back-end housekeeping failed: $e');
    }
  }

  void dispose() {
    _listener?.dispose();
    _watcher?.stop();
    unawaited(_triggers?.dispose());
  }
}
