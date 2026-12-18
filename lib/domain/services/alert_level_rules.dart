import '../entities/subscription.dart';
import '../entities/subscription_status.dart';
import '../value_objects/alert_level.dart';
import '../value_objects/alert_thresholds.dart';
import '../value_objects/local_date.dart';

/// Days after the due date from which an expired subscription without
/// auto-renew is shown muted instead of red (§3.2).
const int mutedAfterOverdueDays = 30;

/// Alert level of [subscription] on [today] (§3.2, docs/design/01 §2.2).
///
/// - muted: paused, or auto-renew off and overdue by more than
///   [mutedAfterOverdueDays] days. This only drives the colour; whether a
///   reminder is sent is decided by the reminder planner (§8).
/// - danger: overdue, or ≤ `thresholds.dangerDays` days left.
/// - warning: ≤ `thresholds.warningDays` days left.
/// - ok: more than that.
///
/// Days are calendar days (`LocalDate.daysUntil`), not 24-hour periods.
AlertLevel alertLevelFor(
  Subscription subscription,
  LocalDate today, {
  AlertThresholds thresholds = const AlertThresholds(),
}) {
  if (subscription.status == SubscriptionStatus.paused) return AlertLevel.muted;
  if (subscription.noExpiry) return AlertLevel.ok;
  final left = today.daysUntil(subscription.nextDueDate);
  if (!subscription.autoRenew && left < -mutedAfterOverdueDays) {
    return AlertLevel.muted;
  }
  return alertLevelForDaysLeft(left, thresholds: thresholds);
}

/// Colour level for [daysLeft] alone (no status rules).
AlertLevel alertLevelForDaysLeft(
  int daysLeft, {
  AlertThresholds thresholds = const AlertThresholds(),
}) {
  if (daysLeft <= thresholds.dangerDays) return AlertLevel.danger;
  if (daysLeft <= thresholds.warningDays) return AlertLevel.warning;
  return AlertLevel.ok;
}
