import '../entities/subscription.dart';
import '../entities/subscription_status.dart';
import '../value_objects/billing_cycle.dart';
import '../value_objects/cycle_unit.dart';
import '../value_objects/local_date.dart';

// Due-date rules, docs/architecture.md §3.2.
//
// Every due date of a subscription lies on the anchor's "grid":
// `anchor + k × cycle` for k = 0, 1, 2… Month and year steps are always
// computed from the anchor (not from the previous due date) and the day is
// clamped to the end of the target month, so anchor 01-31 gives
// 02-28 (02-29 in leap years) → 03-31 → 04-30, never drifting to the 28th.

/// The [k]-th due date on the grid of [anchor]: `anchor + k × cycle`,
/// with month-end clamping for month/year cycles. [k] must be ≥ 0.
LocalDate addCycles(LocalDate anchor, BillingCycle cycle, int k) {
  RangeError.checkNotNegative(k, 'k');
  final count = cycle.count;
  return switch (cycle.unit) {
    CycleUnit.day => anchor.addDays(k * count),
    CycleUnit.week => anchor.addDays(k * count * 7),
    CycleUnit.month => _addMonthsClamped(anchor, k * count),
    CycleUnit.year => _addMonthsClamped(anchor, k * count * 12),
  };
}

/// First date ≥ [today] reached by stepping [cycle] from [anchor].
///
/// Returns [anchor] itself when it is today or in the future.
/// Month/year steps are anchored on the anchor's day with month-end clamping:
/// anchor 01-31 → 02-28/29 → 03-31 (not 03-28).
LocalDate nextDue(LocalDate anchor, BillingCycle cycle, LocalDate today) =>
    addCycles(anchor, cycle, _firstIndexOnOrAfter(anchor, cycle, today));

/// The due date one period after [due] ("续费一期", §3.2).
///
/// When [due] is on the grid of [anchor] the next grid date is returned, so
/// month-end anchors stay aligned (anchor 01-31: 02-28 → 03-31). When the
/// user moved the due date off the grid (e.g. typed 02-15 by hand), [due]
/// itself becomes the reference: 02-15 → 03-15.
LocalDate advanceOnePeriod(
  LocalDate anchor,
  BillingCycle cycle,
  LocalDate due,
) {
  final k = _firstIndexOnOrAfter(anchor, cycle, due);
  if (addCycles(anchor, cycle, k) == due) {
    return addCycles(anchor, cycle, k + 1);
  }
  return addCycles(due, cycle, 1);
}

/// The [count] due dates that follow [due] (for the edit-form preview
/// "之后：2月17日、3月17日", docs/design/04 §3).
List<LocalDate> followingDueDates(
  LocalDate anchor,
  BillingCycle cycle,
  LocalDate due, {
  int count = 2,
}) {
  final dates = <LocalDate>[];
  var current = due;
  for (var i = 0; i < count; i++) {
    current = advanceOnePeriod(anchor, cycle, current);
    dates.add(current);
  }
  return dates;
}

/// Calendar days from [today] to [due]; negative when overdue (§3.2).
int daysLeft(LocalDate due, LocalDate today) => today.daysUntil(due);

/// Applies the automatic roll-over of §3.2 on [today]:
///
/// - only `active`, non-deleted subscriptions whose `nextDueDate` is before
///   [today] change;
/// - with `autoRenew` the due date moves forward period by period until it
///   is ≥ [today];
/// - without `autoRenew` the status becomes `expired` and the due date stays.
///
/// Returns the same instance when nothing changes, so callers can compare
/// with `identical` to decide whether to write. Timestamps are not touched.
Subscription rollOver(Subscription subscription, LocalDate today) {
  final s = subscription;
  if (s.deletedAt != null ||
      s.noExpiry ||
      s.status != SubscriptionStatus.active ||
      !s.nextDueDate.isBefore(today)) {
    return s;
  }
  if (!s.autoRenew) {
    return s.copyWith(status: SubscriptionStatus.expired);
  }
  return s.copyWith(
    nextDueDate: _rollDue(s.anchorDate, s.cycle, s.nextDueDate, today),
  );
}

LocalDate _rollDue(
  LocalDate anchor,
  BillingCycle cycle,
  LocalDate due,
  LocalDate today,
) {
  final k = _firstIndexOnOrAfter(anchor, cycle, due);
  final onGrid = addCycles(anchor, cycle, k) == due;
  // Off-grid due dates (edited by hand) keep their own grid.
  return nextDue(onGrid ? anchor : due, cycle, today);
}

/// Smallest k ≥ 0 with `addCycles(anchor, cycle, k) >= target`.
int _firstIndexOnOrAfter(
  LocalDate anchor,
  BillingCycle cycle,
  LocalDate target,
) {
  if (!target.isAfter(anchor)) return 0;
  final count = cycle.count;
  switch (cycle.unit) {
    case CycleUnit.day:
    case CycleUnit.week:
      final step = cycle.unit == CycleUnit.day ? count : count * 7;
      final diff = anchor.daysUntil(target);
      return (diff + step - 1) ~/ step;
    case CycleUnit.month:
    case CycleUnit.year:
      final monthsPerStep = cycle.unit == CycleUnit.month ? count : count * 12;
      final monthDiff =
          (target.year * 12 + target.month) - (anchor.year * 12 + anchor.month);
      // Lower bound; clamping can only make a step land earlier, so at most
      // one or two increments follow.
      var k = monthDiff ~/ monthsPerStep;
      if (k < 0) k = 0;
      while (addCycles(anchor, cycle, k).isBefore(target)) {
        k++;
      }
      return k;
  }
}

LocalDate _addMonthsClamped(LocalDate date, int months) {
  final total = date.year * 12 + (date.month - 1) + months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final lastDay = daysInMonth(year, month);
  return LocalDate(year, month, date.day > lastDay ? lastDay : date.day);
}

/// Number of days in [month] (1–12) of [year], Gregorian calendar.
int daysInMonth(int year, int month) => switch (month) {
  2 => _isLeapYear(year) ? 29 : 28,
  4 || 6 || 9 || 11 => 30,
  _ => 31,
};

bool _isLeapYear(int year) =>
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
