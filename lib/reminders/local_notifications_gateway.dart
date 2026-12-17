import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notification_gateway.dart';

/// [NotificationGateway] on flutter_local_notifications (iOS/macOS).
///
/// Notifications are scheduled at absolute instants: the planner computes
/// the local wall-clock time with the device's current time zone rules
/// (including DST), and the instant is handed over in UTC. If the user
/// changes time zone, the next reschedule (launch / resume / any change)
/// recomputes everything — no IANA zone lookup or extra plugin needed.
class LocalNotificationsGateway implements NotificationGateway {
  LocalNotificationsGateway([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const renewActionId = 'renew';
  static const snoozeActionId = 'snooze';

  static final _categories = [
    DarwinNotificationCategory(
      NotificationCategory.single.name,
      actions: [
        DarwinNotificationAction.plain(
          renewActionId,
          '已续费',
          options: {DarwinNotificationActionOption.foreground},
        ),
        DarwinNotificationAction.plain(
          snoozeActionId,
          '稍后提醒',
          options: {DarwinNotificationActionOption.foreground},
        ),
      ],
    ),
    DarwinNotificationCategory(
      NotificationCategory.merged.name,
      actions: [
        DarwinNotificationAction.plain(
          snoozeActionId,
          '稍后提醒',
          options: {DarwinNotificationActionOption.foreground},
        ),
      ],
    ),
  ];

  @override
  Future<void> initialize(
    void Function(NotificationEvent event) onEvent,
  ) async {
    // Permission is asked explicitly when the first subscription is added
    // (§8), not on launch.
    final darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: _categories,
    );
    void handle(NotificationResponse r) => onEvent(_toEvent(r));
    await _plugin.initialize(
      settings: InitializationSettings(iOS: darwin, macOS: darwin),
      onDidReceiveNotificationResponse: handle,
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final response = launch?.notificationResponse;
    if (launch?.didNotificationLaunchApp == true && response != null) {
      handle(response);
    }
  }

  @override
  Future<bool> checkPermissions() async {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final status = await ios.checkPermissions();
      return status?.isEnabled ?? false;
    }
    final mac = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (mac != null) {
      final status = await mac.checkPermissions();
      return status?.isEnabled ?? false;
    }
    return false;
  }

  @override
  Future<bool> requestPermission() async {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    final mac = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (mac != null) {
      return await mac.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<int> pendingCount() async =>
      (await _plugin.pendingNotificationRequests()).length;

  @override
  Future<void> schedule({
    required int id,
    required DateTime fireAt,
    required String title,
    required String body,
    required NotificationCategory category,
    required String payload,
  }) {
    final darwin = DarwinNotificationDetails(
      categoryIdentifier: category == NotificationCategory.plain
          ? null
          : category.name,
      threadIdentifier: 'due',
    );
    return _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(fireAt.toUtc(), tz.UTC),
      notificationDetails: NotificationDetails(iOS: darwin, macOS: darwin),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
      payload: payload,
    );
  }

  static NotificationEvent _toEvent(NotificationResponse r) => (
    kind: switch (r.actionId) {
      renewActionId => NotificationEventKind.renewed,
      snoozeActionId => NotificationEventKind.snoozed,
      _ => NotificationEventKind.tapped,
    },
    notificationId: r.id,
    payload: r.payload,
  );
}
