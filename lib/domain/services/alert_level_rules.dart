import '../entities/subscription.dart';
import '../value_objects/alert_level.dart';
import '../value_objects/alert_thresholds.dart';
import '../value_objects/local_date.dart';

/// Alert level of [subscription] on [today] (§3.2): danger = overdue or
/// ≤ dangerDays, warning = ≤ warningDays, ok = more, muted = paused.
AlertLevel alertLevelFor(
  Subscription subscription,
  LocalDate today, {
  AlertThresholds thresholds = const AlertThresholds(),
}) {
  // TODO(A1): implement + unit tests (see muted open question in report).
  throw UnimplementedError('alertLevelFor (task A1)');
}
