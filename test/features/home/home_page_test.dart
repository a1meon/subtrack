import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/subscription_repository.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/entities/subscription_view.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/features/home/view/home_compact.dart';
import 'package:subtrack/features/home/view/home_wide.dart';
import 'package:subtrack/features/home/view/share_bar.dart';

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
  testWidgets('phone: title, summary per currency, groups sorted by due', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(HomeCompact), findsOneWidget);
    expect(find.text('订阅'), findsWidgets);
    expect(find.text('本月预计支出'), findsOneWidget);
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
    expect(find.text('2 天'), findsOneWidget);
  });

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

  testWidgets('filter 即将到期 hides green rows; 按平台 rolls up', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('即将到期'));
    await tester.pumpAndSettle();
    expect(find.textContaining('· 工作号'), findsNothing);
    expect(find.textContaining('· 个人号'), findsWidgets);
    await tester.tap(find.text('按平台'));
    await tester.pumpAndSettle();
    expect(find.text('2 个账号 · 每月 \$220.00'), findsOneWidget);
  });

  testWidgets('tapping the amount toggles yearly', (tester) async {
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
  });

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

  testWidgets('Mac window: sidebar + list + overview detail', (tester) async {
    await pumpApp(
      tester,
      size: const Size(1180, 760),
      platform: TargetPlatform.macOS,
    );
    expect(find.byType(HomeWide), findsOneWidget);
    expect(find.text('全部订阅'), findsWidgets);
    expect(find.text('每月费用 · 按平台'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('· 工作号'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('· 工作号'));
    await tester.pumpAndSettle();
    // Detail pane shows the ChatGPT platform with both accounts.
    expect(find.text('2 个账号 · 每月 \$220.00'), findsOneWidget);
    expect(find.text('工作号'), findsOneWidget);
    expect(find.text('个人号'), findsOneWidget);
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
    'summary card excludes expired, paused and unknown-price items from count and share bar',
    (tester) async {
      final c = await pumpApp(tester);
      final store = c.read(inMemoryStoreProvider);
      // Sample data has 4 active subscriptions:
      // sub-1 (ChatGPT $200), sub-2 (ChatGPT $20), sub-3 (Claude $20), sub-4 (RunningHub ¥399/yr).
      // Mark sub-3 expired and sub-2 unknown price -> only sub-1 (USD) and sub-4 (CNY) count.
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

      expect(find.text('2 项订阅'), findsOneWidget);
      expect(find.byType(ShareBar), findsOneWidget);
      // Share bar reflects primary currency only and omits expired Claude.
      expect(find.textContaining('Claude 100%'), findsNothing);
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

      expect(find.text('0 项订阅'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.byType(ShareBar), findsNothing);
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
      expect(find.text('已过期 2 天'), findsOneWidget);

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

        expect(find.text('已过期 2 天'), findsOneWidget);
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
}
