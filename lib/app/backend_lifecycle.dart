import 'dart:async';

import 'package:flutter/widgets.dart';

import '../reminders/reminder_refresh_triggers.dart';
import '../reminders/time_change_watcher.dart';
import '../shared/app_logger.dart';
import '../shared/log_redactor.dart';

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
    Future<void> Function()? startSync,
    Future<void> Function()? onSyncResume,
    Future<void> Function()? refreshSystemProxy,
    Future<void> Function()? checkRuleUpdates,
    Future<void> Function()? checkAppUpdate,
    Stream<Object?>? systemTimeChanges,
    TimeChangeWatcher Function(void Function() onChange)? watcher,
    this._debounce = const Duration(milliseconds: 300),
  }) : _refreshTimeZone = refreshTimeZone ?? (() async {}),
       _startSync = startSync ?? (() async {}),
       _onSyncResume = onSyncResume ?? (() async {}),
       _refreshSystemProxy = refreshSystemProxy ?? (() async {}),
       _checkRuleUpdates = checkRuleUpdates ?? (() async {}),
       _checkAppUpdate = checkAppUpdate ?? (() async {}),
       _systemTimeChanges = systemTimeChanges ?? const Stream.empty(),
       _makeWatcher =
           watcher ?? ((onChange) => TimeChangeWatcher(onChange: onChange));

  final Future<void> Function() _rollOverdue;
  final Future<void> Function() _purgeDeleted;
  final Future<void> Function() _startReminders;
  final Future<void> Function() _rescheduleAll;
  final Future<void> Function() _refreshTimeZone;
  final Future<void> Function() _startSync;
  final Future<void> Function() _onSyncResume;
  final Future<void> Function() _refreshSystemProxy;
  final Future<void> Function() _checkRuleUpdates;
  final Future<void> Function() _checkAppUpdate;
  final Stream<Object?> _systemTimeChanges;
  final TimeChangeWatcher Function(void Function() onChange) _makeWatcher;
  final Duration _debounce;

  AppLifecycleListener? _listener;
  TimeChangeWatcher? _watcher;
  ReminderRefreshTriggers? _triggers;
  bool _ruleCheckInFlight = false;
  bool _appUpdateCheckInFlight = false;
  bool _disposed = false;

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
    // A failed clock, reminder or housekeeping step must not prevent
    // restoring the signed-in account and draining its offline queue.
    for (final step in [
      _refreshTimeZone,
      _rollOverdue,
      _purgeDeleted,
      _startReminders,
      _startSync,
    ]) {
      if (_disposed) return;
      await _guard(step);
    }
    if (_disposed) return;
    _triggerRuleUpdates();
    _triggerAppUpdate();
  }

  /// Back in the foreground: refresh reminders (debounced), refresh the OS
  /// proxy cache, trigger sync, and check for OTA rule and app updates.
  @visibleForTesting
  void onResumed() {
    if (_disposed) return;
    _triggers?.trigger('resume');
    unawaited(_onResumeNetworkTasks());
  }

  Future<void> _onResumeNetworkTasks() async {
    await _guard(_refreshSystemProxy);
    if (_disposed) return;
    unawaited(_guard(_onSyncResume));
    _triggerRuleUpdates();
    _triggerAppUpdate();
  }

  void _triggerRuleUpdates() {
    if (_disposed || _ruleCheckInFlight) return;
    _ruleCheckInFlight = true;
    unawaited(() async {
      try {
        await _checkRuleUpdates();
      } on Object catch (e) {
        appLogger.w('Rule update check failed: ${LogRedactor.redact('$e')}');
      } finally {
        _ruleCheckInFlight = false;
      }
    }());
  }

  void _triggerAppUpdate() {
    if (_disposed || _appUpdateCheckInFlight) return;
    _appUpdateCheckInFlight = true;
    unawaited(() async {
      try {
        await _checkAppUpdate();
      } on Object catch (e) {
        appLogger.w('App update check failed: ${LogRedactor.redact('$e')}');
      } finally {
        _appUpdateCheckInFlight = false;
      }
    }());
  }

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
    _disposed = true;
    _listener?.dispose();
    _watcher?.stop();
    unawaited(_triggers?.dispose());
  }
}
