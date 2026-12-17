// TEMPORARY — delete this file once task A1 (domain due-date / alert /
// validation rules) is merged. Agreed with the coordinator on 2026-12-17.
//
// The UI always calls the domain functions first. Only when they still
// throw `UnimplementedError` (A1 not landed) do we fall back to the local
// stand-ins below, so screens can be built, tested and demoed. Any other
// exception is rethrown. After A1: replace calls to `uiNextDue` etc. with
// the domain functions directly and remove this file and its test.
import '../domain/entities/subscription.dart';
import '../domain/entities/subscription_draft.dart';
import '../domain/entities/subscription_status.dart';
import '../domain/services/alert_level_rules.dart';
import '../domain/services/draft_validation.dart';
import '../domain/services/due_date.dart';
import '../domain/value_objects/alert_level.dart';
import '../domain/value_objects/billing_cycle.dart';
import '../domain/value_objects/cycle_unit.dart';
import '../domain/value_objects/local_date.dart';

/// `nextDue` from the domain; TODO(A1): call `nextDue` directly.
LocalDate uiNextDue(LocalDate anchor, BillingCycle cycle, LocalDate today) {
  try {
    return nextDue(anchor, cycle, today);
  } on UnimplementedError {
    var k = 0;
    while (fallbackStep(anchor, cycle, k).isBefore(today)) {
      k++;
    }
    return fallbackStep(anchor, cycle, k);
  }
}

/// `advanceOnePeriod` from the domain; TODO(A1): call it directly.
LocalDate uiAdvanceOnePeriod(
  LocalDate anchor,
  BillingCycle cycle,
  LocalDate due,
) {
  try {
    return advanceOnePeriod(anchor, cycle, due);
  } on UnimplementedError {
    var k = 0;
    while (!fallbackStep(anchor, cycle, k).isAfter(due)) {
      k++;
    }
    return fallbackStep(anchor, cycle, k);
  }
}

/// `alertLevelFor` from the domain; TODO(A1): call it directly.
AlertLevel uiAlertLevel(Subscription subscription, LocalDate today) {
  try {
    return alertLevelFor(subscription, today);
  } on UnimplementedError {
    if (subscription.status == SubscriptionStatus.paused) {
      return AlertLevel.muted;
    }
    final days = today.daysUntil(subscription.nextDueDate);
    if (!subscription.autoRenew && days < -30) return AlertLevel.muted;
    if (days <= 3) return AlertLevel.danger;
    if (days <= 7) return AlertLevel.warning;
    return AlertLevel.ok;
  }
}

/// `validateDraft` from the domain; TODO(A1): call it directly. The
/// fallback returns no problems: the form validates its own fields.
List<String> uiValidateDraft(SubscriptionDraft draft) {
  try {
    return validateDraft(draft);
  } on UnimplementedError {
    return const [];
  }
}

/// The k-th billing date from [anchor] with month-end clamping
/// (anchor 01-31 → 02-28/29 → 03-31), docs/architecture.md §3.2.
LocalDate fallbackStep(LocalDate anchor, BillingCycle cycle, int k) {
  switch (cycle.unit) {
    case CycleUnit.day:
      return anchor.addDays(k * cycle.count);
    case CycleUnit.week:
      return anchor.addDays(k * cycle.count * 7);
    case CycleUnit.month:
    case CycleUnit.year:
      final months = k * cycle.count * (cycle.unit == CycleUnit.year ? 12 : 1);
      final total = anchor.month - 1 + months;
      final year = anchor.year + total ~/ 12;
      final month = total % 12 + 1;
      final lastDay = LocalDate(year, month + 1, 1).addDays(-1).day;
      return LocalDate(
        year,
        month,
        anchor.day > lastDay ? lastDay : anchor.day,
      );
  }
}
