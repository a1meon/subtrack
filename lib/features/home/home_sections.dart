import '../../domain/entities/platform.dart';
import '../../domain/entities/subscription_status.dart';
import '../../domain/entities/subscription_view.dart';
import '../../domain/services/cost_summary.dart';
import '../../domain/value_objects/alert_level.dart';
import '../../domain/value_objects/money.dart';
import '../../domain/value_objects/monthly_total.dart';

// Pure home-page logic (docs/design/04 §1), kept free of Flutter so it can
// be unit-tested.

/// Home filter segments: 全部 · 即将到期 · 按平台.
enum HomeFilter { all, upcoming, byPlatform }

/// List groups, in display order.
enum HomeGroupKind {
  overdue('已过期'),
  within7('7 天内'),
  thisMonth('本月'),
  later('之后'),
  noExpiry('不限时'),
  paused('已暂停');

  const HomeGroupKind(this.title);
  final String title;
}

/// One titled group of rows.
class HomeGroup {
  const HomeGroup(this.kind, this.views);

  final HomeGroupKind kind;
  final List<SubscriptionView> views;
}

bool isPaused(SubscriptionView v) =>
    v.subscription.status == SubscriptionStatus.paused;

HomeGroupKind groupKindOf(SubscriptionView v) {
  if (isPaused(v)) return HomeGroupKind.paused;
  if (v.subscription.noExpiry) return HomeGroupKind.noExpiry;
  final d = v.daysLeft;
  if (d < 0) return HomeGroupKind.overdue;
  if (d <= 7) return HomeGroupKind.within7;
  if (d <= 30) return HomeGroupKind.thisMonth;
  return HomeGroupKind.later;
}

/// Due date ascending; same day by price descending (unknown last).
int compareForList(SubscriptionView a, SubscriptionView b) {
  final byDate = a.subscription.nextDueDate.compareTo(
    b.subscription.nextDueDate,
  );
  if (byDate != 0) return byDate;
  final pa = a.subscription.priceMinor ?? -1;
  final pb = b.subscription.priceMinor ?? -1;
  return pb.compareTo(pa);
}

/// Groups [views] for the "全部" list; empty groups are omitted.
List<HomeGroup> groupHomeViews(Iterable<SubscriptionView> views) {
  final buckets = {
    for (final k in HomeGroupKind.values) k: <SubscriptionView>[],
  };
  for (final v in views) {
    buckets[groupKindOf(v)]!.add(v);
  }
  return [
    for (final k in HomeGroupKind.values)
      if (buckets[k]!.isNotEmpty)
        HomeGroup(k, buckets[k]!..sort(compareForList)),
  ];
}

/// Red and yellow only (即将到期 filter, sidebar count).
bool isUpcoming(SubscriptionView v) =>
    v.alertLevel == AlertLevel.danger || v.alertLevel == AlertLevel.warning;

/// Case-insensitive match on platform, account, plan and note.
bool matchesQuery(SubscriptionView v, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  return [
    v.platform.name,
    v.account.label,
    v.subscription.planName,
    v.subscription.note ?? '',
  ].any((s) => s.toLowerCase().contains(q));
}

/// One row of the "按平台" view and of the Mac sidebar.
class PlatformRollup {
  const PlatformRollup({
    required this.platform,
    required this.views,
    required this.accountCount,
    required this.monthly,
  });

  final Platform platform;

  /// Sorted by due date.
  final List<SubscriptionView> views;
  final int accountCount;

  /// Monthly cost per currency (known prices, not paused).
  final List<Money> monthly;

  /// Nearest non-paused subscription, for the trailing badge; one without
  /// an expiry date only when nothing else is active.
  SubscriptionView? get next {
    final active = views.where((v) => !isPaused(v));
    return active.where((v) => !v.subscription.noExpiry).firstOrNull ??
        active.firstOrNull;
  }
}

/// Rolls [views] up per platform, ordered by nearest due date.
List<PlatformRollup> rollupByPlatform(Iterable<SubscriptionView> views) {
  final byPlatform = <String, List<SubscriptionView>>{};
  for (final v in views) {
    byPlatform.putIfAbsent(v.platform.id, () => []).add(v);
  }
  final rollups = [
    for (final list in byPlatform.values)
      PlatformRollup(
        platform: list.first.platform,
        views: list..sort(compareForList),
        accountCount: list.map((v) => v.account.id).toSet().length,
        monthly: sumMonthlyByCurrency(list),
      ),
  ];
  rollups.sort((a, b) {
    final na = a.next ?? a.views.first;
    final nb = b.next ?? b.views.first;
    if (na.subscription.noExpiry != nb.subscription.noExpiry) {
      return na.subscription.noExpiry ? 1 : -1;
    }
    return compareForList(na, nb);
  });
  return rollups;
}

/// Monthly cost per currency over [views]; only subscriptions accepted by
/// [countsTowardsMonthlyTotal] are included. Currencies are ordered by
/// subscription count, then amount.
List<Money> sumMonthlyByCurrency(Iterable<SubscriptionView> views) {
  final sums = <String, (int, int)>{};
  for (final v in views) {
    final minor = v.monthlyCostMinor;
    final currency = v.subscription.currency;
    if (!countsTowardsMonthlyTotal(v.subscription) ||
        minor == null ||
        currency == null) {
      continue;
    }
    final (amount, count) = sums[currency] ?? (0, 0);
    sums[currency] = (amount + minor, count + 1);
  }
  final entries = sums.entries.toList()
    ..sort((a, b) {
      final byCount = b.value.$2.compareTo(a.value.$2);
      return byCount != 0 ? byCount : b.value.$1.compareTo(a.value.$1);
    });
  return [
    for (final e in entries) Money(priceMinor: e.value.$1, currency: e.key),
  ];
}

/// A segment of the summary card's platform share bar.
class ShareSlice {
  const ShareSlice({
    required this.label,
    required this.fraction,
    this.isOther = false,
  });

  final String label;
  final double fraction;

  /// The grey "其他" bucket.
  final bool isOther;
}

/// Data for the monthly summary card (docs/design/02 §1).
class SpendSummary {
  const SpendSummary({
    required this.totals,
    required this.activeCount,
    required this.slices,
    required this.next,
  });

  /// Per-currency totals; the currency with the most subscriptions first.
  final List<Money> totals;

  /// Subscriptions counted towards [totals] (matching
  /// [countsTowardsMonthlyTotal]).
  final int activeCount;

  /// Platform shares of the first currency; ≤ [maxSlices] + "其他".
  final List<ShareSlice> slices;

  /// Next payment: the nearest non-muted subscription that is actually
  /// charged (not `noExpiry`, not bundled with another plan), or null.
  final SubscriptionView? next;

  Money? get primary => totals.firstOrNull;
  List<Money> get others => totals.skip(1).toList();
}

/// Number of coloured slices before the rest is merged into "其他".
const maxSlices = 6;

/// Orders service [totals] (most subscriptions first) and computes shares
/// of the primary currency from [views].
SpendSummary buildSpendSummary(
  List<MonthlyTotal> totals,
  List<SubscriptionView> views,
) {
  final ordered = [...totals]
    ..sort((a, b) {
      final byCount = b.subscriptionCount.compareTo(a.subscriptionCount);
      if (byCount != 0) return byCount;
      final byAmount = b.total.priceMinor.compareTo(a.total.priceMinor);
      return byAmount != 0
          ? byAmount
          : a.total.currency.compareTo(b.total.currency);
    });
  final primary = ordered.firstOrNull?.total.currency;
  final perPlatform = <String, int>{};
  var sum = 0;
  if (primary != null) {
    for (final v in views) {
      if (!countsTowardsMonthlyTotal(v.subscription)) continue;
      final minor = v.monthlyCostMinor;
      if (minor == null || minor <= 0 || v.subscription.currency != primary) {
        continue;
      }
      perPlatform[v.platform.name] =
          (perPlatform[v.platform.name] ?? 0) + minor;
      sum += minor;
    }
  }
  final sorted = perPlatform.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final slices = <ShareSlice>[];
  if (sum > 0) {
    var rest = 0;
    for (var i = 0; i < sorted.length; i++) {
      if (i < maxSlices) {
        slices.add(
          ShareSlice(label: sorted[i].key, fraction: sorted[i].value / sum),
        );
      } else {
        rest += sorted[i].value;
      }
    }
    if (rest > 0) {
      slices.add(ShareSlice(label: '其他', fraction: rest / sum, isOther: true));
    }
  }
  final sortedViews = [...views]..sort(compareForList);
  final countedCount = ordered.fold<int>(
    0,
    (count, t) => count + t.subscriptionCount,
  );
  return SpendSummary(
    totals: [for (final t in ordered) t.total],
    activeCount: countedCount,
    slices: slices,
    next: sortedViews
        .where(
          (v) =>
              v.alertLevel != AlertLevel.muted &&
              !v.subscription.noExpiry &&
              !v.subscription.isBundled,
        )
        .firstOrNull,
  );
}

/// Legend entries: top 3 slices, the remainder merged into "其他".
List<ShareSlice> legendSlices(List<ShareSlice> slices) {
  if (slices.length <= 4) return slices;
  final rest = slices.skip(3).fold<double>(0, (s, e) => s + e.fraction);
  return [
    ...slices.take(3),
    ShareSlice(label: '其他', fraction: rest, isOther: true),
  ];
}
