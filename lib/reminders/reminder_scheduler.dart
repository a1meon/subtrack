import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/local/drift_device_settings_store.dart';
import '../data/repositories/reminder_service.dart';
import '../data/repositories/subscription_repository.dart';
import '../domain/entities/planned_reminder.dart';
import '../domain/entities/reminder_settings.dart';
import '../domain/entities/subscription_view.dart';
import '../domain/services/clock.dart';
import '../domain/services/reminder_settings_validation.dart';
import '../domain/services/reminder_settings_validation_exception.dart';
import '../domain/value_objects/local_date.dart';
import '../shared/app_logger.dart';
import '../shared/combine_latest.dart';
import 'device_time_zone.dart';
import 'notification_gateway.dart';
import 'reminder_planner.dart';
import 'reminder_text.dart';

/// [ReminderService] that schedules local notifications (§8).
///
/// Every reschedule cancels everything, re-plans from the local data and
/// schedules the earliest [maxScheduledNotifications] notifications (iOS
/// allows 64 pending). Snoozed notifications ("稍后提醒") are persisted in
/// the device settings so a reschedule keeps them; they count towards the
/// 60.
///
/// Triggers: [start] (app launch), [rescheduleAll] (direct),
/// [requestReschedule] (debounced: app resume, time zone / clock changes,
/// see `ReminderRefreshTriggers`), and automatically after any
/// subscription or reminder-settings change (debounced). Bursts of
/// triggers within [_debounce] collapse into one reschedule.
///
/// Reminders are placed on the wall clock of [_timeZone]'s current zone,
/// read at reschedule time, so a reschedule after a time zone change keeps
/// each reminder at its local date and hour in the new zone.
class ReminderScheduler implements ReminderService {
  ReminderScheduler({
    required this._subscriptions,
    required this._settings,
    required this._gateway,
    required this._clock,
    required this._renew,
    DeviceTimeZone? timeZone,
    this._debounce = const Duration(milliseconds: 500),
    this._debugBuild = kDebugMode,
  }) : _timeZone = timeZone ?? DeviceTimeZone.system();

  final SubscriptionRepository _subscriptions;
  final DriftDeviceSettingsStore _settings;
  final NotificationGateway _gateway;
  final Clock _clock;
  final DeviceTimeZone _timeZone;

  /// "续费一期" for one subscription (notification action 「已续费」).
  final Future<void> Function(String subscriptionId) _renew;
  final Duration _debounce;
  final bool _debugBuild;

  static const _snoozeKey = 'reminder_snoozes';
  static const testNotificationId = 0x7fffffff;
  static const debugNotificationId = 0x7ffffffe;

  late final StreamController<List<String>> _openRequests =
      StreamController<List<String>>.broadcast(
        onListen: _flushPendingOpenRequests,
      );
  final List<List<String>> _pendingOpenRequests = [];
  final List<_Entry> _oneOffs = [];
  final List<StreamSubscription<Object?>> _listeners = [];
  Timer? _debounceTimer;
  Future<void> _queue = Future.value();
  bool _started = false;
  bool _disposed = false;

  /// Subscription ids of tapped notifications; the app navigates to the
  /// platform detail (one id) or home (several), docs/design/04 §5.
  Stream<List<String>> get openRequests => _openRequests.stream;

  /// Initialises notifications, schedules once and follows data changes.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _gateway.initialize(
      (event) => unawaited(
        _onEvent(event).catchError((Object e) {
          appLogger.e('Handling a notification response failed: $e');
        }),
      ),
    );
    _listeners
      ..add(_subscriptions.watchHome().listen((_) => _scheduleSoon()))
      ..add(_settings.watchReminderSettings().listen((_) => _scheduleSoon()));
  }

  Future<void> dispose() async {
    _disposed = true;
    _debounceTimer?.cancel();
    _pendingOpenRequests.clear();
    for (final l in _listeners) {
      await l.cancel();
    }
    await _openRequests.close();
  }

  /// Debounced [rescheduleAll]; calls within the debounce window collapse.
  void requestReschedule() => _scheduleSoon();

  void _scheduleSoon() {
    if (_disposed) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounce, () async {
      try {
        await rescheduleAll();
      } on Object catch (e) {
        appLogger.w('Reminder reschedule failed: ${e.runtimeType}');
      }
    });
  }

  @override
  Future<bool> checkPermissions() => _gateway.checkPermissions();

  @override
  Future<bool> ensurePermission() => _gateway.requestPermission();

  /// Pending notifications as reported by the OS (acceptance check for the
  /// 60 limit, §8). Waits for a reschedule in progress first.
  Future<int> pendingNotificationCount() async {
    await _queue;
    return _gateway.pendingCount();
  }

  @override
  Future<void> rescheduleAll() {
    final run = _queue.then((_) => _reschedule());
    // Keep the queue alive after a failure.
    _queue = run.catchError((Object e) {
      appLogger.e('Rescheduling reminders failed: $e');
    });
    return run;
  }

  Future<void> _reschedule() async {
    if (_disposed) return;
    final now = _clock.now();
    final views = await _subscriptions.watchHome().first;
    if (_disposed) return;
    final settings = await _settings.reminderSettings();
    final snoozes = (await _loadSnoozes())
        .where((e) => e.fireAt.isAfter(now))
        .toList();
    if (_disposed) return;
    _oneOffs.removeWhere((e) => !e.fireAt.isAfter(now));

    final planned = _planned(views, settings, now, maxScheduledNotifications);
    appLogger.d(
      'Rescheduling ${planned.length} reminders in ${_timeZone.current.name}',
    );
    final all = [...planned, ...snoozes, ..._oneOffs]
      ..sort((a, b) => a.fireAt.compareTo(b.fireAt));

    await _gateway.cancelAll();
    for (final e in all.take(maxScheduledNotifications)) {
      await _gateway.schedule(
        id: e.id,
        fireAt: e.fireAt,
        title: e.title,
        body: e.body,
        category: e.category,
        payload: e.payload,
      );
    }
    await _saveSnoozes(snoozes);
  }

  @override
  Future<void> sendTestNotification() async {
    final entry = _Entry(
      id: testNotificationId,
      fireAt: _clock.now().add(const Duration(seconds: 5)),
      title: 'SubTrack 测试通知',
      body: '提醒工作正常。订阅到期前会这样提醒你。',
      category: NotificationCategory.plain,
      ids: const [],
    );
    _oneOffs
      ..removeWhere((e) => e.id == entry.id)
      ..add(entry);
    await _scheduleEntry(entry);
  }

  /// Debug builds only: fires the next planned reminder (or a sample) after
  /// [d], for acceptance testing (§8 "把提醒时间改为 1 分钟后").
  @override
  Future<void> debugFireIn(Duration d) async {
    if (!_debugBuild) return;
    final now = _clock.now();
    final views = await _subscriptions.watchHome().first;
    final settings = await _settings.reminderSettings();
    final next = _planned(views, settings, now, 1).firstOrNull;
    final entry = _Entry(
      id: debugNotificationId,
      fireAt: now.add(d),
      title: next?.title ?? 'SubTrack 调试提醒',
      body: next?.body ?? '当前没有待发的提醒。',
      category: next?.category ?? NotificationCategory.plain,
      ids: next?.ids ?? const [],
    );
    _oneOffs
      ..removeWhere((e) => e.id == entry.id)
      ..add(entry);
    await _scheduleEntry(entry);
  }

  @override
  Stream<List<PlannedReminder>> watchUpcoming(Duration window) =>
      combineLatest3(
        _subscriptions.watchHome(),
        _settings.watchReminderSettings(),
        _timeZone.watch(),
        (views, settings, zone) {
          final now = _clock.now();
          final end = now.add(window);
          return [
            for (final n in planNotifications(
              subscriptions: [for (final v in views) v.subscription],
              settings: settings,
              now: now,
              limit: 1000,
              zone: zone,
            ))
              if (n.reminder.fireAt.isBefore(end)) n.reminder,
          ];
        },
      );

  @override
  Stream<ReminderSettings> watchSettings() => _settings.watchReminderSettings();

  /// Validates and saves the device settings, then reschedules (debounced,
  /// together with the settings-stream listener). Throws
  /// [ReminderSettingsValidationException] without saving when invalid.
  @override
  Future<void> updateSettings(ReminderSettings s) async {
    final problems = validateReminderSettings(s);
    if (problems.isNotEmpty) {
      throw ReminderSettingsValidationException(problems);
    }
    await _settings.saveReminderSettings(normalizeReminderSettings(s));
    _scheduleSoon();
  }

  Future<void> _onEvent(NotificationEvent event) async {
    final entry = _Entry.fromPayload(event.payload);
    if (entry == null) return;
    switch (event.kind) {
      case NotificationEventKind.tapped:
        if (entry.ids.isNotEmpty) {
          _emitOrBufferOpenRequest(entry.ids);
        }
      case NotificationEventKind.renewed:
        for (final id in entry.ids) {
          await _renew(id);
        }
        await rescheduleAll();
      case NotificationEventKind.snoozed:
        await _snooze(entry);
    }
  }

  /// 「稍后提醒」: the same notification again tomorrow at the current time.
  Future<void> _snooze(_Entry original) async {
    final zone = _timeZone.current;
    final wall = zone.wallClock(_clock.now());
    final fireAt = zone.at(
      LocalDate(wall.year, wall.month, wall.day).addDays(1),
      wall.hour,
      wall.minute,
    );
    final snoozed = original.copyAt(
      fireAt,
      id: notificationIdFor(fireAt, ['snooze', ...original.ids]),
    );
    final snoozes = await _loadSnoozes()
      ..add(snoozed);
    await _saveSnoozes(snoozes);
    await rescheduleAll();
  }

  /// Handles a notification response (exposed for tests).
  @visibleForTesting
  Future<void> handleEvent(NotificationEvent event) => _onEvent(event);

  void _emitOrBufferOpenRequest(List<String> ids) {
    if (_disposed || _openRequests.isClosed) return;
    final copy = List<String>.unmodifiable(ids);
    if (_openRequests.hasListener) {
      _openRequests.add(copy);
    } else {
      _pendingOpenRequests.add(copy);
    }
  }

  void _flushPendingOpenRequests() {
    if (_disposed || _openRequests.isClosed || _pendingOpenRequests.isEmpty) {
      return;
    }
    final pending = List<List<String>>.of(_pendingOpenRequests);
    _pendingOpenRequests.clear();
    for (final ids in pending) {
      _openRequests.add(ids);
    }
  }

  Future<void> _scheduleEntry(_Entry e) => _gateway.schedule(
    id: e.id,
    fireAt: e.fireAt,
    title: e.title,
    body: e.body,
    category: e.category,
    payload: e.payload,
  );

  List<_Entry> _planned(
    List<SubscriptionView> views,
    ReminderSettings settings,
    DateTime now,
    int limit,
  ) {
    final byId = {for (final v in views) v.subscription.id: v};
    return [
      for (final n in planNotifications(
        subscriptions: [for (final v in views) v.subscription],
        settings: settings,
        now: now,
        limit: limit,
        zone: _timeZone.current,
      ))
        () {
          final text = notificationText(n, byId);
          return _Entry(
            id: n.reminder.notificationId,
            fireAt: n.reminder.fireAt,
            title: text.title,
            body: text.body,
            category: n.items.length == 1
                ? NotificationCategory.single
                : NotificationCategory.merged,
            ids: n.reminder.subscriptionIds,
          );
        }(),
    ];
  }

  Future<List<_Entry>> _loadSnoozes() async {
    final json = await _settings.watchJson(_snoozeKey).first;
    final items = json?['items'];
    if (items is! List<Object?>) return [];
    return [
      for (final i in items)
        if (i is Map<String, Object?>) ?_Entry.fromJson(i),
    ];
  }

  Future<void> _saveSnoozes(List<_Entry> snoozes) =>
      _settings.putJson(_snoozeKey, {
        'items': [for (final s in snoozes) s.toJson()],
      });
}

/// One notification to schedule (planned, snoozed or one-off).
class _Entry {
  const _Entry({
    required this.id,
    required this.fireAt,
    required this.title,
    required this.body,
    required this.category,
    required this.ids,
  });

  final int id;
  final DateTime fireAt;
  final String title;
  final String body;
  final NotificationCategory category;
  final List<String> ids;

  _Entry copyAt(DateTime at, {required int id}) => _Entry(
    id: id,
    fireAt: at,
    title: title,
    body: body,
    category: category,
    ids: ids,
  );

  /// Payload carries only ids and display text, never credentials.
  String get payload =>
      jsonEncode({'ids': ids, 't': title, 'b': body, 'c': category.name});

  Map<String, Object?> toJson() => {
    'id': id,
    'at': fireAt.toUtc().toIso8601String(),
    'ids': ids,
    't': title,
    'b': body,
    'c': category.name,
  };

  static _Entry? fromJson(Map<String, Object?> j) {
    try {
      return _Entry(
        id: j['id']! as int,
        fireAt: DateTime.parse(j['at']! as String).toLocal(),
        title: j['t']! as String,
        body: j['b']! as String,
        category: NotificationCategory.values.byName(j['c']! as String),
        ids: (j['ids']! as List<Object?>).cast<String>(),
      );
    } on Object {
      return null;
    }
  }

  static _Entry? fromPayload(String? payload) {
    if (payload == null) return null;
    try {
      final j = jsonDecode(payload) as Map<String, Object?>;
      return _Entry(
        id: 0,
        fireAt: DateTime.fromMillisecondsSinceEpoch(0),
        title: j['t']! as String,
        body: j['b']! as String,
        category: NotificationCategory.values.byName(j['c']! as String),
        ids: (j['ids']! as List<Object?>).cast<String>(),
      );
    } on Object {
      return null;
    }
  }
}
