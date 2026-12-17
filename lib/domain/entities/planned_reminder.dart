import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/money.dart';

part 'planned_reminder.freezed.dart';

/// One planned (possibly merged) notification (§8): all reminder items
/// with the same [fireAt] become a single notification.
@freezed
abstract class PlannedReminder with _$PlannedReminder {
  const factory PlannedReminder({
    /// `hash(fireAt, sorted subscriptionIds)` as a positive 31-bit int.
    required int notificationId,
    required DateTime fireAt,
    required List<String> subscriptionIds,

    /// Totals per currency, for "共 $60.00".
    required List<Money> totals,
  }) = _PlannedReminder;
}
