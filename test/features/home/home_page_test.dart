import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/subscription_repository.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/entities/subscription_view.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/features/home/view/home_compact.dart';
import 'package:subtrack/features/home/view/home_wide.dart';
import 'package:subtrack/features/home/view/spend_summary_card.dart';

import '../../helpers/pump_app.dart';

class _FailingRepo implements SubscriptionRepository {
  @override
  Stream<List<SubscriptionView>> watchHome() => Stream.error(StateError('db'));
  @override
  Stream<SubscriptionView?> watch(String id) => const Stream.empty();
  @override
  Future<Subscription> upsert(SubscriptionDraft draft) =>
      throw UnimplementedError();
  @override
  Future<void> delete(String id) async {}
  @override
  Future<LocalDate> renewOnePeriod(String id) => throw UnimplementedError();
  @override
  Future<void> setNextDueDate(String id, LocalDate due) async {}
}

void main() {
  testWidgets(
    'phone: title, summary per currency without ShareBar, groups sorted by due',
    (tester) async {
      await pumpApp(tester, brightness: Brightness.dark);
      expect(find.byType(HomeCompact), findsOneWidget);
      expect(find.byType(SpendSummaryCard), findsOneWidget);
      expect(find.text('订阅'), findsWidgets);
      expect(find.text('本月预计支出'), findsOneWidget);
      // V2: zero ShareBar percentage legends inside summary card.
      expect(
        find.descendant(
          of: find.byType(SpendSummaryCard),
          matching: find.textContaining('%'),
        ),
        findsNothing,
      );
      // Sample data: 3 USD subscriptions → USD is primary; CNY on its own line.
      expect(find.text('+ ¥33.25'), findsOneWidget);
      expect(find.text('7 天内'), findsOneWidget);
      expect(find.text('之后'), findsOneWidget);
      final plus = tester.getTopLeft(find.textContaining('· 个人号').first).dy;
      final pro = tester.getTopLeft(find.textContaining('· 个人').last).dy;
      expect(
        plus,
        lessThan(pro),
        reason: 'due in 2 days is listed before 5 days',
      );
      expect(find.text('明天'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('sub-2')),
          matching: find.text('2 天后'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('rows expose a spoken label with level and actions', (
    tester,
  ) async {
    await pumpApp(tester);
    final handle = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel(
        RegExp(r'ChatGPT，账号 个人号，Plus 套餐，每月 20.00 美元，2 天后到期，紧急'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets(
    '5-category rail filters list, updates summary card and shows VPN empty state',
    (tester) async {
      final c = await pumpApp(tester);
      final store = c.read(inMemoryStoreProvider);
      // Add a video subscription (Netflix ¥68/mo) so we can verify dynamic summary switching.
      store.platforms.add(
        const Platform(
          id: 'netflix',
          name: 'Netflix',
          monogram: 'N',
          colorLight: '#E50914',
          colorDark: '#E50914',
          category: PlatformCategory.video,
        ),
      );
      store.accounts.add(
        Account(
          id: 'acc-netflix',
          platformId: 'netflix',
          label: '家庭',
          sessionKey: 'sess-netflix',
          localUpdatedAt: testNow,
        ),
      );
      store.subscriptions.add(
        Subscription(
          id: 'sub-video',
          accountId: 'acc-netflix',
          planName: '标准',
          priceMinor: 6800,
          currency: 'CNY',
          cycle: BillingCycle.monthly,
          anchorDate: LocalDate(2026, 12, 28),
          nextDueDate: LocalDate(2026, 12, 28),
          localUpdatedAt: testNow,
        ),
      );
      store.notify();
      await tester.pumpAndSettle();

      // Switch to 视频: summary dynamically updates to Netflix only (¥ 68.00).
      await tester.tap(find.text('视频'));
      await tester.pumpAndSettle();
      expect(find.text('本月预计支出 · 视频'), findsOneWidget);
      expect(find.textContaining('68.00'), findsWidgets);
      expect(find.textContaining('1 项有效'), findsOneWidget);
      expect(find.textContaining('· 个人号'), findsNothing);

      // Switch to VPN 节点 (empty in W4 Step 1): shows minimal empty state + add button.
      await tester.ensureVisible(find.text('VPN 节点'));
      await tester.tap(find.text('VPN 节点'));
      await tester.pumpAndSettle();
      expect(find.text('本月预计支出 · VPN 节点'), findsOneWidget);
      expect(find.text('当前分类暂无订阅'), findsOneWidget);
      expect(find.text('添加订阅'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);

      // Switch back to 全部: restores all subscriptions.
      await tester.tap(find.text('全部'));
      await tester.pumpAndSettle();
      expect(find.text('本月预计支出'), findsOneWidget);
      expect(find.textContaining('· 个人号'), findsWidgets);
    },
  );

  testWidgets('tapping the amount or 年度 switch toggles yearly', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('本月预计支出'));
    await tester.pumpAndSettle();
    expect(
      find.text('本月预计支出'),
      findsOneWidget,
      reason: 'label is not the button',
    );
    await tester.tap(find.textContaining(r'$').first);
    await tester.pumpAndSettle();
    expect(find.text('全年预计支出'), findsOneWidget);

    // Compact spring 月度 | 年度 switch toggles back to monthly.
    await tester.tap(find.text('月度'));
    await tester.pumpAndSettle();
    expect(find.text('本月预计支出'), findsOneWidget);
  });

  testWidgets(
    'phone: tapping row expands single-row inline accordion; tapping another collapses first',
    (tester) async {
      await pumpApp(tester);
      expect(find.text('管理平台'), findsNothing);

      // Tap first row (ChatGPT · 个人号) -> expands inline drawer.
      await tester.tap(find.byKey(const ValueKey('sub-2')));
      await tester.pumpAndSettle();
      expect(find.text('续费一期'), findsOneWidget);
      expect(find.text('编辑'), findsOneWidget);
      expect(find.text('管理平台'), findsOneWidget);

      // Tap second row (Claude · 个人) -> collapses first and keeps only 1 expanded.
      await tester.tap(find.byKey(const ValueKey('sub-3')));
      await tester.pumpAndSettle();
      expect(find.text('管理平台'), findsOneWidget);
    },
  );

  testWidgets(
    'phone: swipe left beyond threshold renews one period with undo toast',
    (tester) async {
      final c = await pumpApp(tester);
      final rowFinder = find.byKey(const ValueKey('sub-2'));

      // Short swipe (< 70px) snaps back without renewing.
      await tester.drag(rowFinder, const Offset(-40, 0));
      await tester.pumpAndSettle();
      var sub = c
          .read(inMemoryStoreProvider)
          .subscriptions
          .firstWhere((s) => s.id == 'sub-2');
      expect(sub.nextDueDate, LocalDate(2026, 12, 19));

      // Left swipe beyond threshold (> 70px) renews one period.
      await tester.drag(rowFinder, const Offset(-110, 0));
      await tester.pumpAndSettle();
      sub = c
          .read(inMemoryStoreProvider)
          .subscriptions
          .firstWhere((s) => s.id == 'sub-2');
      expect(sub.nextDueDate, LocalDate(2027, 1, 19));
      expect(find.text('撤销'), findsOneWidget);
    },
  );

  testWidgets('empty state', (tester) async {
    await pumpApp(tester, seed: false);
    expect(find.text('还没有订阅'), findsOneWidget);
    expect(find.text('添加订阅'), findsOneWidget);
  });

  testWidgets('error state with retry', (tester) async {
    await pumpApp(
      tester,
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(_FailingRepo()),
      ],
    );
    expect(find.text('加载失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });

  testWidgets('Mac window: sidebar + list + overview detail & category sync', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(1180, 760),
      platform: TargetPlatform.macOS,
      brightness: Brightness.dark,
    );
    expect(find.byType(HomeWide), findsOneWidget);
    expect(find.text('全部订阅'), findsWidgets);
    expect(find.text('每月费用 · 按平台'), findsOneWidget);

    await tester.ensureVisible(find.textContaining('· 工作号'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('· 工作号'));
    await tester.pumpAndSettle();
    // Detail pane glides in ChatGPT platform with both accounts.
    expect(find.text('2 个账号 · 每月 \$220.00'), findsOneWidget);
    expect(find.text('工作号'), findsOneWidget);
    expect(find.text('个人号'), findsOneWidget);

    // Sidebar category entry synchronizes with middle category bar.
    await tester.tap(find.text('VPN 节点').first);
    await tester.pumpAndSettle();
    expect(find.text('当前分类暂无订阅'), findsOneWidget);
  });

  testWidgets('medium width uses the icon rail', (tester) async {
    await pumpApp(
      tester,
      size: const Size(800, 700),
      platform: TargetPlatform.macOS,
    );
    expect(find.byType(HomeWide), findsOneWidget);
    expect(find.text('搜索 ⌘F'), findsNothing);
    expect(find.byTooltip('即将到期'), findsOneWidget);
  });

  for (final scale in [1.35, 2.0]) {
    testWidgets('large text ×$scale does not overflow', (tester) async {
      await pumpApp(tester, textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('dark theme renders', (tester) async {
    await pumpApp(tester, brightness: Brightness.dark);
    expect(tester.takeException(), isNull);
    expect(find.text('本月预计支出'), findsOneWidget);
  });

  testWidgets(
    'summary card excludes expired, paused and unknown-price items from active count',
    (tester) async {
      final c = await pumpApp(tester);
      final store = c.read(inMemoryStoreProvider);
      final idx2 = store.subscriptions.indexWhere((s) => s.id == 'sub-2');
      store.subscriptions[idx2] = store.subscriptions[idx2].copyWith(
        priceMinor: null,
        currency: null,
      );
      final idx3 = store.subscriptions.indexWhere((s) => s.id == 'sub-3');
      store.subscriptions[idx3] = store.subscriptions[idx3].copyWith(
        status: SubscriptionStatus.expired,
      );
      store.notify();
      await tester.pumpAndSettle();

      expect(find.textContaining('2 项有效'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SpendSummaryCard),
          matching: find.textContaining('%'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'summary card renders empty dash and zero count when all prices are unknown',
    (tester) async {
      final c = await pumpApp(tester);
      final store = c.read(inMemoryStoreProvider);
      for (var i = 0; i < store.subscriptions.length; i++) {
        store.subscriptions[i] = store.subscriptions[i].copyWith(
          priceMinor: null,
          currency: null,
        );
      }
      store.notify();
      await tester.pumpAndSettle();

      expect(find.textContaining('0 项有效'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '393pt narrow screen stacks price and long overdue badge without overflow',
    (tester) async {
      final c = await pumpApp(tester, size: const Size(393, 844));
      final store = c.read(inMemoryStoreProvider);
      final idx = store.subscriptions.indexWhere((s) => s.id == 'sub-1');
      store.subscriptions[idx] = store.subscriptions[idx].copyWith(
        nextDueDate: LocalDate(2026, 12, 15), // 已过期 2 天
      );
      store.notify();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('已过期 2 天'), findsWidgets);

      final rowFinder = find.byKey(const ValueKey('sub-1'));
      expect(rowFinder, findsOneWidget);
      final priceRect = tester.getRect(
        find.descendant(of: rowFinder, matching: find.text(r'$200.00')),
      );
      final badgeRect = tester.getRect(
        find.descendant(of: rowFinder, matching: find.text('已过期 2 天')),
      );
      // Compact trailing column stacks price above the long status badge.
      expect(priceRect.bottom, lessThanOrEqualTo(badgeRect.top));

      // Title keeps generous width instead of being crushed below ~100pt.
      final titleRect = tester.getRect(
        find.descendant(
          of: rowFinder,
          matching: find.textContaining('ChatGPT'),
        ),
      );
      expect(titleRect.width, greaterThanOrEqualTo(140));
    },
  );

  for (final scale in [1.3, 1.5]) {
    testWidgets(
      '393pt narrow screen with long overdue badge at ×$scale does not overflow',
      (tester) async {
        final c = await pumpApp(
          tester,
          size: const Size(393, 844),
          textScale: scale,
        );
        final store = c.read(inMemoryStoreProvider);
        final idx = store.subscriptions.indexWhere((s) => s.id == 'sub-1');
        store.subscriptions[idx] = store.subscriptions[idx].copyWith(
          nextDueDate: LocalDate(2026, 12, 15),
        );
        store.notify();
        await tester.pumpAndSettle();

        expect(find.text('已过期 2 天'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('SubscriptionRow tooltip formats UTC lastReadAt in local time', (
    tester,
  ) async {
    final c = await pumpApp(tester);
    final store = c.read(inMemoryStoreProvider);
    final idx = store.accounts.indexWhere(
      (a) => a.id == 'acc-chatgpt-personal',
    );
    store.accounts[idx] = store.accounts[idx].copyWith(
      readStatus: ReadStatus.ok,
      lastReadAt: DateTime(2026, 12, 17, 9, 12).toUtc(),
    );
    store.notify();
    await tester.pumpAndSettle();

    final rowFinder = find.byKey(const ValueKey('sub-2'));
    final tooltip = tester.widget<Tooltip>(
      find.descendant(of: rowFinder, matching: find.byType(Tooltip)),
    );
    expect(tooltip.message, contains('上次读取：今天 09:12'));
  });

  testWidgets('refresh saves what was read, not just the read status', (
    tester,
  ) async {
    final c = await pumpApp(
      tester,
      size: const Size(1280, 800),
      platform: TargetPlatform.macOS,
    );
    final store = c.read(inMemoryStoreProvider);
    final i = store.accounts.indexWhere((a) => a.id == 'acc-claude');
    store.accounts[i] = store.accounts[i].copyWith(readStatus: ReadStatus.ok);
    store.notify();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('刷新（⌘R）'));
    await tester.pumpAndSettle();

    expect(find.text('已更新 1 个账号'), findsOneWidget);
    final sub = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
    expect((sub.planName, sub.nextDueDate), ('Plus', testToday.addDays(17)));
  });
}
