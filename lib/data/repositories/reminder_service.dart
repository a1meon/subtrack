import '../../domain/entities/planned_reminder.dart';
import '../../domain/entities/reminder_settings.dart';

/// docs/architecture.md §13.
abstract interface class ReminderService {
  /// Returns whether OS notification permission is currently enabled without
  /// prompting the user.
  Future<bool> checkPermissions();
  Future<bool> ensurePermission();
  Future<void> rescheduleAll();
  Future<void> sendTestNotification(); // 5 秒后
  Stream<List<PlannedReminder>> watchUpcoming(
    Duration window,
  ); // "即将到来的提醒"，默认 14 天
  Stream<ReminderSettings> watchSettings(); // 设备级
  Future<void> updateSettings(ReminderSettings s);
  Future<void> debugFireIn(Duration d); // 仅 debug 构建
}
