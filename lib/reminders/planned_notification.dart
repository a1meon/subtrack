import 'package:freezed_annotation/freezed_annotation.dart';

import '../domain/entities/planned_reminder.dart';
import 'reminder_item.dart';

part 'planned_notification.freezed.dart';

/// A [PlannedReminder] together with the items merged into it, used to
/// write the notification text.
@freezed
abstract class PlannedNotification with _$PlannedNotification {
  const factory PlannedNotification({
    required PlannedReminder reminder,

    /// Sorted by subscription id; one per subscription.
    required List<ReminderItem> items,
  }) = _PlannedNotification;
}
