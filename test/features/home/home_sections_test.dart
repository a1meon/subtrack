import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/services/cost_summary.dart';
import 'package:subtrack/domain/value_objects/alert_level.dart';
import 'package:subtrack/domain/value_objects/money.dart';
import 'package:subtrack/domain/value_objects/monthly_total.dart';
import 'package:subtrack/features/home/home_sections.dart';

import '../../helpers/fixtures.dart';

void main() {
  test('groups in order; empty groups omitted', () {
    final groups = groupHomeViews([
      view('later', days: 40),
      view('soon', days: 5),
      view('over', days: -2),
      view('month', days: 20),
      view('paused', days: 1, status: SubscriptionStatus.paused),
    ]);
    expect(groups.map((g) => g.kind), [
      HomeGroupKind.overdue,
      HomeGroupKind.within7,
      HomeGroupKind.thisMonth,
      HomeGroupKind.later,
      HomeGroupKind.paused,
    ]);
    expect(
      groupHomeViews([view('x', days: 3)]).single.kind,
      HomeGroupKind.within7,
    );
  });

  test('boundaries: 7 days is within7, 8–30 this month, 31 later', () {
    expect(groupKindOf(view('a', days: 7)), HomeGroupKind.within7);
    expect(groupKindOf(view('a', days: 8)), HomeGroupKind.thisMonth);
    expect(groupKindOf(view('a', days: 30)), HomeGroupKind.thisMonth);
    expect(groupKindOf(view('a', days: 31)), HomeGroupKind.later);
    expect(groupKindOf(view('a', days: 0)), HomeGroupKind.within7);
  });

  test('same day sorts by price descending, unknown price last', () {
    final g = groupHomeViews([
      view('cheap', days: 2, price: 100),
      view('unknown', days: 2, price: null),
      view('dear', days: 2, price: 9000),
      view('earlier', days: 1, price: 1),
    ]).single;
    expect(g.views.map((v) => v.subscription.id), [
      'earlier',
      'dear',
      'cheap',
      'unknown',
    ]);
  });

  test('upcoming = red + yellow only', () {
    expect(isUpcoming(view('a', days: 2)), isTrue);
    expect(isUpcoming(view('a', days: 6)), isTrue);
    expect(isUpcoming(view('a', days: 9)), isFalse);
    expect(
      isUpcoming(view('a', days: 1, status: SubscriptionStatus.paused)),
      isFalse,
    );
  });

  test(
    'sumMonthlyByCurrency skips paused, expired, cancelled and unknown prices',
    () {
      final sums = sumMonthlyByCurrency([
        view('a', days: 1, price: 2000),
        view('b', days: 1, price: 3000, currency: 'CNY'),
        view('c', days: 1, price: 1000, currency: 'CNY'),
        view('d', days: 1, price: null),
        view('e', days: 1, price: 5000, status: SubscriptionStatus.paused),
        view('f', days: -2, price: 8000, status: SubscriptionStatus.expired),
        view('g', days: 3, price: 9000, status: SubscriptionStatus.cancelled),
      ]);
      expect(sums, const [
        Money(priceMinor: 4000, currency: 'CNY'),
        Money(priceMinor: 2000, currency: 'USD'),
      ]);
    },
  );

  test('summary: primary currency has the most subscriptions', () {
    final s = buildSpendSummary(
      const [
        MonthlyTotal(
          total: Money(priceMinor: 99999, currency: 'CNY'),
          subscriptionCount: 1,
        ),
        MonthlyTotal(
          total: Money(priceMinor: 4000, currency: 'USD'),
          subscriptionCount: 2,
        ),
      ],
      [
        view('a', days: 5, platformId: 'x', price: 3000),
        view('b', days: 2, platformId: 'y', price: 1000),
        view('c', days: 9, platformId: 'z', price: 99999, currency: 'CNY'),
      ],
    );
    expect(s.primary?.currency, 'USD');
    expect(s.others.single.currency, 'CNY');
    expect(s.slices.map((e) => e.label), ['X', 'Y']);
    expect(s.slices.first.fraction, closeTo(0.75, 1e-9));
    expect(s.next?.subscription.id, 'b');
    expect(s.activeCount, 3);
  });

  test('more than 6 platforms merge into 其他; legend keeps 3 + 其他', () {
    final views = [
      for (var i = 0; i < 8; i++)
        view('s$i', days: 10, platformId: 'p$i', price: 1000 * (8 - i)),
    ];
    final s = buildSpendSummary(const [
      MonthlyTotal(
        total: Money(priceMinor: 1, currency: 'USD'),
        subscriptionCount: 8,
      ),
    ], views);
    expect(s.slices.length, 7);
    expect(s.slices.last.isOther, isTrue);
    final legend = legendSlices(s.slices);
    expect(legend.length, 4);
    expect(legend.last.label, '其他');
    final total = s.slices.fold<double>(0, (a, e) => a + e.fraction);
    expect(total, closeTo(1, 1e-9));
  });

  test('summary aligns share bar and count with countsTowardsMonthlyTotal', () {
    final views = [
      view('active-usd-1', days: 5, platformId: 'chatgpt', price: 3000),
      view('active-usd-2', days: 2, platformId: 'claude', price: 1000),
      view(
        'active-cny',
        days: 9,
        platformId: 'runninghub',
        price: 3325,
        currency: 'CNY',
      ),
      view(
        'expired-usd',
        days: -3,
        platformId: 'expired_plat',
        price: 9000,
        status: SubscriptionStatus.expired,
      ),
      view(
        'cancelled-usd',
        days: 4,
        platformId: 'cancelled_plat',
        price: 8000,
        status: SubscriptionStatus.cancelled,
      ),
      view(
        'paused-usd',
        days: 4,
        platformId: 'paused_plat',
        price: 7000,
        status: SubscriptionStatus.paused,
      ),
      view('unknown-price', days: 6, platformId: 'unknown_plat', price: null),
    ];
    final totals = summarizeMonthly(views.map((v) => v.subscription));
    final s = buildSpendSummary(totals, views);

    expect(s.primary, const Money(priceMinor: 4000, currency: 'USD'));
    expect(s.others, const [Money(priceMinor: 3325, currency: 'CNY')]);
    // Only the 3 counted subscriptions (2 USD + 1 CNY).
    expect(s.activeCount, 3);
    // Share bar only includes active, priced primary-currency platforms.
    expect(s.slices.map((e) => e.label), ['CHATGPT', 'CLAUDE']);
    expect(s.slices[0].fraction, closeTo(0.75, 1e-9));
    expect(s.slices[1].fraction, closeTo(0.25, 1e-9));
  });

  test('summary with only unknown-price or non-active items has zero count and no slices', () {
    final views = [
      view('unknown', days: 3, platformId: 'a', price: null),
      view(
        'expired',
        days: -2,
        platformId: 'b',
        price: 2000,
        status: SubscriptionStatus.expired,
      ),
      view(
        'paused',
        days: 5,
        platformId: 'c',
        price: 1500,
        status: SubscriptionStatus.paused,
      ),
    ];
    final totals = summarizeMonthly(views.map((v) => v.subscription));
    final s = buildSpendSummary(totals, views);

    expect(s.primary, isNull);
    expect(s.others, isEmpty);
    expect(s.slices, isEmpty);
    expect(s.activeCount, 0);
  });

  test('rollup counts distinct accounts', () {
    final r = rollupByPlatform([
      view('a', days: 5, platformId: 'g', accountId: 'w'),
      view('b', days: 2, platformId: 'g', accountId: 'p'),
      view('c', days: 1, platformId: 'c'),
    ]);
    expect(r.map((e) => e.platform.id), ['c', 'g']);
    expect(r.last.accountCount, 2);
    expect(r.last.monthly.single.priceMinor, 4000);
  });

  test('search matches platform, account and plan', () {
    final v = view('a', days: 1, platformId: 'chatgpt', accountId: '工作号');
    expect(matchesQuery(v, 'chat'), isTrue);
    expect(matchesQuery(v, '工作'), isTrue);
    expect(matchesQuery(v, 'plan'), isTrue);
    expect(matchesQuery(v, 'zzz'), isFalse);
  });

  test('noExpiry never counts as overdue or as the next payment', () {
    final pack = view('pack', days: -40, level: AlertLevel.ok, noExpiry: true);
    final gift = view('gift', days: 1, price: 0, isBundled: true);
    final paid = view('paid', days: 12);
    expect(groupKindOf(pack), HomeGroupKind.noExpiry);
    expect(groupHomeViews([pack, paid]).map((g) => g.kind), [
      HomeGroupKind.thisMonth,
      HomeGroupKind.noExpiry,
    ]);
    expect(
      buildSpendSummary(const [], [pack, gift, paid]).next?.subscription.id,
      'paid',
    );
    expect(buildSpendSummary(const [], [pack, gift]).next, isNull);
  });

  test('rollup badge prefers a dated subscription over a noExpiry one', () {
    final rollups = rollupByPlatform([
      view(
        'pack',
        days: -40,
        level: AlertLevel.ok,
        noExpiry: true,
        platformId: 'vpn',
      ),
      view('b', days: 20, platformId: 'vpn'),
      view(
        'c',
        days: -90,
        level: AlertLevel.ok,
        noExpiry: true,
        platformId: 'api',
      ),
    ]);
    expect(rollups.map((r) => r.platform.id), ['vpn', 'api']);
    expect(rollups.first.next?.subscription.id, 'b');
    expect(rollups.last.next?.subscription.id, 'c');
  });
}
