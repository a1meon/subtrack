/// What the user did with a delivered notification.
enum NotificationEventKind {
  /// Tapped the notification body.
  tapped,

  /// Tapped 「已续费」.
  renewed,

  /// Tapped 「稍后提醒」.
  snoozed,
}

/// A user response to a notification, decoded from its payload.
typedef NotificationEvent = ({
  NotificationEventKind kind,
  int? notificationId,
  String? payload,
});

/// Notification category: single subscription (has 「已续费」) or merged.
enum NotificationCategory { single, merged, plain }

/// Thin wrapper over the OS notification API so the scheduler can be unit
/// tested. The production implementation uses flutter_local_notifications.
abstract interface class NotificationGateway {
  /// Registers categories/actions and starts delivering [NotificationEvent]s
  /// (including the one that launched the app, if any).
  Future<void> initialize(void Function(NotificationEvent event) onEvent);

  /// Returns whether OS notification permission is currently enabled without
  /// prompting the user.
  Future<bool> checkPermissions();

  /// Asks for alert/sound/badge permission; true when granted.
  Future<bool> requestPermission();

  Future<void> cancelAll();

  /// How many notifications the OS currently holds as pending (scheduled,
  /// not yet delivered). iOS keeps at most 64; we schedule at most 60.
  Future<int> pendingCount();

  /// Schedules a one-shot notification at [fireAt] (an absolute instant).
  Future<void> schedule({
    required int id,
    required DateTime fireAt,
    required String title,
    required String body,
    required NotificationCategory category,
    required String payload,
  });
}
