import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';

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
}
