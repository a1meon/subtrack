import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/di.dart';
import '../../domain/entities/planned_reminder.dart';
import '../../domain/entities/reminder_settings.dart';

part 'reminder_controller.g.dart';

/// Device-level reminder settings (§8).
@riverpod
Stream<ReminderSettings> reminderSettings(Ref ref) =>
    ref.watch(reminderServiceProvider).watchSettings();

/// "接下来 14 天的提醒" (docs/design/04 §5 point 7).
@riverpod
Stream<List<PlannedReminder>> upcomingReminders(Ref ref) =>
    ref.watch(reminderServiceProvider).watchUpcoming(const Duration(days: 14));

/// Last known notification permission: null = not asked yet in this
/// session, false = denied (home and reminder banners), true = granted.
@Riverpod(keepAlive: true)
class NotificationPermission extends _$NotificationPermission {
  @override
  bool? build() => null;

  /// Requests permission if needed (first subscription added, §8).
  Future<bool> ensure() async {
    final granted = await ref.read(reminderServiceProvider).ensurePermission();
    state = granted;
    return granted;
  }
}
