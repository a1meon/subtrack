import 'dart:async';

import 'package:flutter/widgets.dart';

import '../reminders/time_change_watcher.dart';
import '../shared/app_logger.dart';

/// Back-end housekeeping (§3.2, §5, §8):
///
/// - launch: roll overdue subscriptions forward, purge old soft deletes,
///   start the reminder scheduler (which schedules once);
/// - every return to the foreground, and whenever the device time zone or
///   clock changes while running: roll forward again and reschedule all
///   reminders.
class BackendLifecycle {
  BackendLifecycle({
    required this._rollOverdue,
    required this._purgeDeleted,
    required this._startReminders,
    required this._rescheduleAll,
    TimeChangeWatcher Function(void Function() onChange)? watcher,
  }) : _makeWatcher =
           watcher ?? ((onChange) => TimeChangeWatcher(onChange: onChange));

  final Future<void> Function() _rollOverdue;
  final Future<void> Function() _purgeDeleted;
  final Future<void> Function() _startReminders;
  final Future<void> Function() _rescheduleAll;
  final TimeChangeWatcher Function(void Function() onChange) _makeWatcher;

  AppLifecycleListener? _listener;
  TimeChangeWatcher? _watcher;

  Future<void> start() async {
    _listener = AppLifecycleListener(onResume: onResumed);
    _watcher = _makeWatcher(() => unawaited(refresh()))..start();
    await _guard(() async {
      await _rollOverdue();
      await _purgeDeleted();
      await _startReminders();
    });
  }

  @visibleForTesting
  void onResumed() {
    // The refresh below covers any zone change made while in background.
    _watcher?.resetBaseline();
    unawaited(refresh());
  }

  /// Roll overdue subscriptions forward, then reschedule all reminders.
  Future<void> refresh() => _guard(() async {
    await _rollOverdue();
    await _rescheduleAll();
  });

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
  }
}
