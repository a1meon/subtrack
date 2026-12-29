import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/domain/entities/account_label.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/features/subscriptions/view/subscription_editor.dart';

import '../../helpers/pump_app.dart';

Future<void> enterPrice(WidgetTester tester, String value) async {
  final field = find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == '必填',
  );
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('add: platform → manual → form; preview updates; save', (
    tester,
  ) async {
    final container = await pumpApp(tester, location: '/subscriptions/new');
    expect(find.text('添加订阅'), findsOneWidget);
    await tester.tap(find.text('Claude'));
    await tester.pumpAndSettle();
    // Readable platform: method step offers the read flow (F5).
    expect(find.text('登录并自动读取'), findsOneWidget);
    await tester.tap(find.text('手动填写'));
    await tester.pumpAndSettle();

    // Core 3-row form shows 金额, 周期, 下次扣费日, and quiet preview; save disabled until price is set.
    expect(find.text('金额'), findsOneWidget);
    expect(find.text('周期'), findsOneWidget);
    expect(find.text('下次扣费日'), findsOneWidget);
    expect(find.textContaining('下次到期 '), findsOneWidget);
    await enterPrice(tester, '20');

    await tester.tap(find.byKey(const ValueKey('editor_mobile_save_button')));
    await tester.pumpAndSettle();
    final subs = container.read(inMemoryStoreProvider).subscriptions;
    expect(subs.length, 5);
    final added = subs.last;
    expect(added.priceMinor, 2000);
    expect(added.accountId, 'acc-claude');
    expect(added.nextDueDate, LocalDate(2027, 1, 16));
    expect(find.text('已保存'), findsOneWidget);
  });

  testWidgets('validation: bad price shows an inline error', (tester) async {
    await pumpApp(tester, location: '/subscriptions/new?platform=chatgpt');
    await enterPrice(tester, '1.234');
    await tester.tap(find.byKey(const ValueKey('editor_mobile_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('请输入有效金额，最多两位小数'), findsOneWidget);
  });

  testWidgets('account note is optional and stays out of the list', (
    tester,
  ) async {
    final c = await pumpApp(tester);
    final store = c.read(inMemoryStoreProvider);
    store.accounts.clear();
    store.subscriptions.clear();
    store.notify();
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    // ignore: unawaited_futures
    GoRouter.of(context).push('/subscriptions/new?platform=chatgpt');
    await tester.pumpAndSettle();
    await enterPrice(tester, '20');
    await tester.tap(find.byKey(const ValueKey('editor_mobile_save_button')));
    await tester.pumpAndSettle();
    expect(store.subscriptions, hasLength(1));
    expect(store.accounts.single.label, AccountLabel.first);
    expect(find.textContaining(AccountLabel.first), findsNothing);
  });

  testWidgets('new account label must be unique on the platform', (
    tester,
  ) async {
    await pumpApp(tester, location: '/subscriptions/new?platform=chatgpt');
    await tester.tap(find.byKey(const ValueKey('form_more_options_toggle')));
    await tester.pumpAndSettle();
    final selectAccount = find.byTooltip('选择账号');
    await tester.ensureVisible(selectAccount);
    await tester.tap(selectAccount);
    await tester.pumpAndSettle();
    await tester.tap(find.text('＋ 新账号').last);
    await tester.pumpAndSettle();
    final label = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.hintText == '选填，如邮箱或「工作号」',
    );
    await tester.enterText(label, '工作号');
    await enterPrice(tester, '20');
    await tester.tap(find.byKey(const ValueKey('editor_mobile_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('这个平台已有同名账号，请换一个备注'), findsOneWidget);
  });

  testWidgets('edit: prefilled, past due date offers the computed one', (
    tester,
  ) async {
    await pumpApp(tester, location: '/subscriptions/sub-2/edit');
    expect(find.text('编辑订阅'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    expect(find.text('删除订阅'), findsOneWidget);
    expect(find.textContaining('下次到期 12月19日'), findsOneWidget);
  });

  testWidgets('Mac: editor opens as a centred panel', (tester) async {
    await pumpApp(
      tester,
      size: const Size(1180, 760),
      platform: TargetPlatform.macOS,
    );
    await tester.tap(find.text('添加'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(
      tester.getSize(find.byType(SubscriptionEditor)).width,
      lessThanOrEqualTo(560),
    );
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets(
    'phone: edit pushed from detail saves and returns; cancel asks when dirty',
    (tester) async {
      final c = await pumpApp(tester, location: '/platforms/claude');
      await tester.tap(find.text('编辑'));
      await tester.pumpAndSettle();
      await enterPrice(tester, '25');
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('放弃修改？'), findsOneWidget);
      await tester.tap(find.text('继续编辑'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor_mobile_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('放弃修改？'), findsNothing);
      expect(find.text('编辑订阅'), findsNothing);
      expect(find.text('Claude'), findsOneWidget);
      final s = c
          .read(inMemoryStoreProvider)
          .subscriptions
          .firstWhere((s) => s.id == 'sub-3');
      expect(s.priceMinor, 2500);
      expect(s.manualFields, contains('priceMinor'));
    },
  );
}
