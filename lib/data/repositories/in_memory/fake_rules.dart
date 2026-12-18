import '../../../domain/entities/subscription.dart';
import '../../../domain/entities/subscription_status.dart';
import '../../../domain/services/cost_summary.dart';
import '../../../domain/value_objects/alert_level.dart';

/// Alert level helper for in-memory fakes; mirrors domain `alertLevelFor`.
AlertLevel fakeAlertLevel(Subscription s, int daysLeft) {
  if (s.status == SubscriptionStatus.paused) return AlertLevel.muted;
  if (s.noExpiry) return AlertLevel.ok;
  if (daysLeft <= 3) return AlertLevel.danger;
  if (daysLeft <= 7) return AlertLevel.warning;
  return AlertLevel.ok;
}

/// Monthly cost helper for in-memory fakes; delegates to domain `monthlyCostOf`.
int? fakeMonthlyCostMinor(Subscription s) => monthlyCostOf(s);
