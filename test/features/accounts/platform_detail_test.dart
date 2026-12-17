import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reader_service.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_status.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('ChatGPT: two accounts, totals, privacy hint, add card', (
    tester,
  ) async {
    await pumpApp(
      tester,
      location: '/platforms/chatgpt?account=acc-chatgpt-work',
    );
    expect(find.text('ChatGPT'), findsOneWidget);
    expect(find.text('2 个账号 · 每月 \$220.00'), findsOneWidget);
    expect(find.textContaining('可登录后自动读取'), findsOneWidget);
    // Nearest due first: 个人号 (2 days) before 工作号 (12 days).
    final personal = tester.getTopLeft(find.text('个人号')).dy;
    final work = tester.getTopLeft(find.text('工作号')).dy;
    expect(personal, lessThan(work));
    expect(find.text('手动记录'), findsNWidgets(2));
    await tester.scrollUntilVisible(find.text('添加账号'), 200);
    expect(find.text('添加账号'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('renew one period moves the due date and offers undo', (
    tester,
  ) async {
    final c = await pumpApp(tester, location: '/platforms/claude');
    await tester.tap(find.text('续费一期'));
    await tester.pumpAndSettle();
    final s = c
        .read(inMemoryStoreProvider)
        .subscriptions
        .firstWhere((s) => s.id == 'sub-3');
    expect(s.nextDueDate.toString(), '2027-01-22');
    expect(s.manualFields, contains('nextDueDate'));
    expect(find.text('撤销'), findsOneWidget);
  });

  testWidgets(
    'renew one period works when price is unknown and undo restores',
    (tester) async {
      final c = await pumpApp(tester, location: '/platforms/claude');
      final store = c.read(inMemoryStoreProvider);
      final idx = store.subscriptions.indexWhere((s) => s.id == 'sub-3');
      store.subscriptions[idx] = store.subscriptions[idx].copyWith(
        priceMinor: null,
        currency: null,
      );
      store.notify();
      await tester.pumpAndSettle();

      expect(find.textContaining('价格未知'), findsWidgets);
      await tester.tap(find.text('续费一期'));
      await tester.pumpAndSettle();
      var s = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
      expect(s.nextDueDate.toString(), '2027-01-22');
      expect(s.priceMinor, isNull);
      expect(find.text('撤销'), findsOneWidget);

      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      s = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
      expect(s.nextDueDate.toString(), '2026-12-22');
    },
  );

  testWidgets('rename validates uniqueness; delete asks first', (tester) async {
    final c = await pumpApp(tester, location: '/platforms/chatgpt');
    await tester.tap(find.byTooltip('更多操作').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑账号备注'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '工作号');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('这个平台已有同名账号，请换一个备注'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('更多操作').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除账号'));
    await tester.pumpAndSettle();
    expect(find.textContaining('本机保存的登录也会一起清除'), findsOneWidget);
    await tester.tap(find.text('删除账号').last);
    await tester.pumpAndSettle();
    expect(
      c
          .read(inMemoryStoreProvider)
          .accounts
          .where((a) => a.platformId == 'chatgpt')
          .length,
      1,
    );
  });

  testWidgets('unknown platform', (tester) async {
    await pumpApp(tester, location: '/platforms/nope');
    expect(find.text('找不到这个平台'), findsOneWidget);
  });

  testWidgets(
    'readable platform account menu clears local login with confirmation',
    (tester) async {
      final loggedOutIds = <String>[];
      final c = await pumpApp(
        tester,
        location: '/platforms/claude',
        readerBuilder: (store) =>
            _TrackingReaderService(store, onLogout: loggedOutIds.add),
      );
      // Mark account as connected so logout visibly resets readStatus.
      final store = c.read(inMemoryStoreProvider);
      final idx = store.accounts.indexWhere((a) => a.id == 'acc-claude');
      store.accounts[idx] = store.accounts[idx].copyWith(
        readStatus: ReadStatus.ok,
        lastReadAt: testNow,
      );
      store.notify();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('更多操作').first);
      await tester.pumpAndSettle();
      expect(find.text('清除本机登录'), findsOneWidget);
      await tester.tap(find.text('清除本机登录'));
      await tester.pumpAndSettle();
      expect(find.textContaining('清除 Claude · 个人 的本机登录'), findsOneWidget);

      // Cancel does not call logout.
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(loggedOutIds, isEmpty);

      // Confirm calls logout and resets readStatus to never.
      await tester.tap(find.byTooltip('更多操作').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('清除本机登录'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('清除登录'));
      await tester.pumpAndSettle();

      expect(loggedOutIds, ['acc-claude']);
      expect(
        store.accounts.firstWhere((a) => a.id == 'acc-claude').readStatus,
        ReadStatus.never,
      );
      expect(find.text('已清除本机登录'), findsOneWidget);
    },
  );

  testWidgets('non-readable platform account menu omits clear local login', (
    tester,
  ) async {
    final c = await pumpApp(tester, location: '/platforms/claude');
    final store = c.read(inMemoryStoreProvider);
    store.platforms.add(
      const Platform(
        id: 'custom-1',
        name: 'Notion',
        monogram: 'N',
        colorLight: '#111111',
        colorDark: '#222222',
        category: PlatformCategory.other,
        supportsWebReader: false,
      ),
    );
    store.accounts.add(
      Account(
        id: 'acc-notion',
        platformId: 'custom-1',
        label: '个人',
        sessionKey: 'sess-notion',
        localUpdatedAt: testNow,
      ),
    );
    store.notify();

    final context = tester.element(find.byType(Scaffold).first);
    GoRouter.of(context).go('/platforms/custom-1');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('更多操作').first);
    await tester.pumpAndSettle();
    expect(find.text('编辑账号备注'), findsOneWidget);
    expect(find.text('清除本机登录'), findsNothing);
    expect(find.text('删除账号'), findsOneWidget);
  });
}

class _TrackingReaderService extends InMemoryReaderService {
  _TrackingReaderService(super.store, {required this.onLogout});

  final void Function(String accountId) onLogout;

  @override
  Future<void> logout(String accountId) async {
    onLogout(accountId);
    await super.logout(accountId);
  }
}
