import '../value_objects/billing_cycle.dart';
import '../value_objects/local_date.dart';

// Due-date rules, docs/architecture.md §3.2. Implementation is task A1.

/// First date ≥ [today] reached by stepping [cycle] from [anchor].
///
/// Month/year steps are anchored on the anchor's day with month-end clamping:
/// anchor 01-31 → 02-28/29 → 03-31 (not 03-28).
LocalDate nextDue(LocalDate anchor, BillingCycle cycle, LocalDate today) {
  // TODO(A1): implement with month-end clamping + unit tests.
  throw UnimplementedError('nextDue (task A1)');
}

/// The due date one period after [due] ("续费一期", §3.2), anchored on
/// [anchor] for month-end clamping.
LocalDate advanceOnePeriod(
  LocalDate anchor,
  BillingCycle cycle,
  LocalDate due,
) {
  // TODO(A1): implement + unit tests.
  throw UnimplementedError('advanceOnePeriod (task A1)');
}

/// Calendar days from [today] to [due]; negative when overdue (§3.2).
int daysLeft(LocalDate due, LocalDate today) => today.daysUntil(due);
