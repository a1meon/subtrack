import '../../../domain/entities/subscription.dart';
import '../../../domain/entities/subscription_status.dart';
import '../../../domain/value_objects/alert_level.dart';
import '../../../domain/value_objects/cycle_unit.dart';

// Crude stand-ins used ONLY by the in-memory fakes so the home page shows
// something before task A1 lands. Replace with domain/services once A1 is
// done; do not reuse elsewhere.

/// Rough alert level: paused = muted, ≤3 danger, ≤7 warning.
AlertLevel fakeAlertLevel(Subscription s, int daysLeft) {
  if (s.status == SubscriptionStatus.paused) return AlertLevel.muted;
  if (daysLeft <= 3) return AlertLevel.danger;
  if (daysLeft <= 7) return AlertLevel.warning;
  return AlertLevel.ok;
}

/// Rough monthly cost in minor units; null when the price is unknown.
int? fakeMonthlyCostMinor(Subscription s) {
  final price = s.priceMinor;
  if (price == null) return null;
  final perUnit = switch (s.cycle.unit) {
    CycleUnit.day => price * 30.4375,
    CycleUnit.week => price * 52 / 12,
    CycleUnit.month => price.toDouble(),
    CycleUnit.year => price / 12,
  };
  return (perUnit / s.cycle.count).round();
}
