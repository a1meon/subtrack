import '../domain/entities/planned_reminder.dart';
import '../domain/entities/reminder_settings.dart';
import '../domain/entities/subscription.dart';

/// Pure function that turns subscriptions into a notification plan
/// (docs/architecture.md §8): per offset items, past ones dropped, items at
/// the same `fireAt` merged, at most [limit] entries (iOS allows 64).
List<PlannedReminder> planReminders({
  required List<Subscription> subscriptions,
  required ReminderSettings settings,
  required DateTime now,
  int limit = 60,
}) {
  // TODO(B4): implement + unit tests.
  throw UnimplementedError('planReminders (task B4)');
}
