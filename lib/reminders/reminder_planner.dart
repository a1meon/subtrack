import '../domain/entities/planned_reminder.dart';
import '../domain/entities/reminder_settings.dart';
import '../domain/entities/subscription.dart';
import '../domain/entities/subscription_status.dart';
import '../domain/services/due_date.dart';
import '../domain/value_objects/local_date.dart';
import '../domain/value_objects/money.dart';
import '../shared/stable_hash.dart';
import 'local_zone.dart';
import 'planned_notification.dart';
import 'reminder_item.dart';
import 'system_local_zone.dart';

/// iOS keeps at most 64 pending local notifications; we use 60 (§8).
const int maxScheduledNotifications = 60;

/// How far ahead future periods of auto-renewing subscriptions are planned.
const Duration planningHorizon = Duration(days: 400);

/// Pure function that turns subscriptions into a notification plan
/// (docs/architecture.md §8). See [planNotifications] for the rules.
List<PlannedReminder> planReminders({
  required List<Subscription> subscriptions,
  required ReminderSettings settings,
  required DateTime now,
  int limit = maxScheduledNotifications,
  LocalZone zone = const SystemLocalZone(),
}) => [
  for (final n in planNotifications(
    subscriptions: subscriptions,
    settings: settings,
    now: now,
    limit: limit,
    zone: zone,
  ))
    n.reminder,
];

/// The notification plan with the merged items (for notification text).
///
/// - Deleted subscriptions are skipped; paused ones too when
///   `settings.skipPaused` (default). Auto-renew off is reminded as usual
///   (§16.9); so are cancelled and expired ones whose dates are ahead.
/// - Offsets: `subscription.reminderOffsets` if set, else `settings.offsets`;
///   duplicates and negative values ignored.
/// - fireAt = (due − offset days) at `settings.hour:minute` on the wall
///   clock of [zone] (the device's current time zone; DST gaps move forward,
///   repeated times take the first occurrence). Items with fireAt ≤ [now]
///   are dropped. After a time zone change the plan is recomputed with the
///   new zone, so reminders keep their local date and time.
/// - Auto-renewing active subscriptions are also planned for the following
///   periods (up to [planningHorizon]), so reminders keep coming even if
///   the app is not opened for a while.
/// - Items with the same fireAt are merged into one notification; the
///   earliest [limit] notifications are returned, ordered by fireAt.
List<PlannedNotification> planNotifications({
  required List<Subscription> subscriptions,
  required ReminderSettings settings,
  required DateTime now,
  int limit = maxScheduledNotifications,
  LocalZone zone = const SystemLocalZone(),
}) {
  if (limit <= 0) return const [];
  final horizon = now.add(planningHorizon);
  final byFireAt = <DateTime, List<ReminderItem>>{};
  final byId = <String, Subscription>{};

  for (final s in subscriptions) {
    if (s.deletedAt != null) continue;
    if (s.noExpiry) continue;
    if (settings.skipPaused && s.status == SubscriptionStatus.paused) continue;
    final offsets = {
      for (final o in s.reminderOffsets ?? settings.offsets)
        if (o >= 0) o,
    }.toList()..sort((a, b) => b.compareTo(a));
    if (offsets.isEmpty) continue;
    byId[s.id] = s;

    final repeats = s.autoRenew && s.status == SubscriptionStatus.active;
    var due = s.nextDueDate;
    var produced = 0;
    // A subscription can contribute at most `limit` future items to the
    // first `limit` notifications (each of its items has its own fireAt).
    while (produced < limit) {
      for (final offset in offsets) {
        final fireAt = _fireAt(due, offset, settings, zone);
        if (!fireAt.isAfter(now)) continue;
        if (fireAt.isAfter(horizon)) continue;
        byFireAt
            .putIfAbsent(fireAt, () => [])
            .add(
              ReminderItem(
                subscriptionId: s.id,
                dueDate: due,
                offsetDays: offset,
                fireAt: fireAt,
              ),
            );
        produced++;
      }
      if (!repeats) break;
      due = advanceOnePeriod(s.anchorDate, s.cycle, due);
      if (_fireAt(due, offsets.first, settings, zone).isAfter(horizon)) break;
    }
  }

  final times = byFireAt.keys.toList()..sort();
  return [
    for (final fireAt in times.take(limit))
      _merge(fireAt, byFireAt[fireAt]!, byId),
  ];
}

/// Notification id: `hash(fireAt, sorted subscription ids)` as a positive
/// 31-bit int (§8). Stable across runs.
int notificationIdFor(DateTime fireAt, List<String> sortedSubscriptionIds) {
  final key =
      '${fireAt.millisecondsSinceEpoch}|${sortedSubscriptionIds.join(',')}';
  return fnv1a32(key) & 0x7fffffff;
}

DateTime _fireAt(
  LocalDate due,
  int offset,
  ReminderSettings settings,
  LocalZone zone,
) => zone.at(due.addDays(-offset), settings.hour, settings.minute);

PlannedNotification _merge(
  DateTime fireAt,
  List<ReminderItem> items,
  Map<String, Subscription> byId,
) {
  // A subscription can appear twice at one fireAt only with two periods on
  // the same day (e.g. every day, offsets 0 and 1); keep the nearer one.
  final unique = <String, ReminderItem>{};
  for (final item in items) {
    final existing = unique[item.subscriptionId];
    if (existing == null || item.offsetDays < existing.offsetDays) {
      unique[item.subscriptionId] = item;
    }
  }
  final ids = unique.keys.toList()..sort();
  final totals = <String, int>{};
  for (final id in ids) {
    final subscription = byId[id]!;
    if (subscription.isBundled) continue;
    final price = subscription.price;
    if (price == null || price.priceMinor <= 0) continue;
    totals[price.currency] = (totals[price.currency] ?? 0) + price.priceMinor;
  }
  final currencies = totals.keys.toList()..sort();
  return PlannedNotification(
    reminder: PlannedReminder(
      notificationId: notificationIdFor(fireAt, ids),
      fireAt: fireAt,
      subscriptionIds: ids,
      totals: [
        for (final c in currencies) Money(priceMinor: totals[c]!, currency: c),
      ],
    ),
    items: [for (final id in ids) unique[id]!],
  );
}
