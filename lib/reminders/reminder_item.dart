import 'package:freezed_annotation/freezed_annotation.dart';

import '../domain/value_objects/local_date.dart';

part 'reminder_item.freezed.dart';

/// One reminder before one due date of one subscription (§8):
/// `(subscription, offsetDays, fireAt)`.
@freezed
abstract class ReminderItem with _$ReminderItem {
  const factory ReminderItem({
    required String subscriptionId,

    /// The due date this reminder is about (may be a later period than
    /// `nextDueDate` for auto-renewing subscriptions).
    required LocalDate dueDate,

    /// Days before [dueDate]; 0 = due day.
    required int offsetDays,

    /// Local wall-clock time on the device.
    required DateTime fireAt,
  }) = _ReminderItem;
}
