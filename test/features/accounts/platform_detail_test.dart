import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_direct_secret_vault.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reader_service.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/domain/value_objects/money.dart';
import 'package:subtrack/features/accounts/account_reading.dart';
import 'package:subtrack/features/accounts/view/account_card.dart';
import 'package:subtrack/features/subscriptions/subscription_actions.dart';
import 'package:subtrack/shared/widgets/platform_avatar.dart';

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

  test('fieldValue formats Money, LocalDate, bool and null', () {
    final today = LocalDate(2026, 12, 17);
    expect(
      fieldValue(const Money(priceMinor: 2500, currency: 'USD'), today),
      r'$25.00',
    );
    expect(
      fieldValue(const Money(priceMinor: 2500, currency: 'CNY'), today),
      '¥25.00',
    );
    expect(
      fieldValue(const Money(priceMinor: 1500, currency: 'JPY'), today),
      'JP¥1,500',
    );
    expect(fieldValue(LocalDate(2026, 12, 20), today), '12月20日');
    expect(fieldValue(true, today), '开');
    expect(fieldValue(false, today), '关');
    expect(fieldValue(null, today), '未读取到');
  });

  testWidgets(
    'price conflict after manual edit displays formatted currencies and resolves',
    (tester) async {
      final c = await pumpApp(tester, location: '/platforms/claude');
      final store = c.read(inMemoryStoreProvider);
      final accIdx = store.accounts.indexWhere((a) => a.id == 'acc-claude');
      store.accounts[accIdx] = store.accounts[accIdx].copyWith(
        readStatus: ReadStatus.ok,
        lastReadAt: DateTime(2026, 12, 17, 9, 12).toUtc(),
      );
      final subIdx = store.subscriptions.indexWhere((s) => s.id == 'sub-3');
      store.subscriptions[subIdx] = store.subscriptions[subIdx].copyWith(
        priceMinor: 2500,
        currency: 'CNY',
        manualFields: const {'priceMinor', 'currency'},
      );
      store.notify();
      await tester.pumpAndSettle();

      // AccountCard formats UTC lastReadAt in local time.
      expect(find.textContaining('上次读取 今天 09:12'), findsOneWidget);

      // FakeReadOutcome.ok reads $20.00 (2000 USD).
      await tester.tap(find.text('立即读取'));
      await tester.pumpAndSettle();

      expect(find.text('读取到的价格是 \$20.00，与你填写的 ¥25.00 不同'), findsOneWidget);
      expect(find.textContaining('2500'), findsNothing);
      expect(find.textContaining('2000'), findsNothing);

      await tester.tap(find.text('用读取的').first);
      await tester.pumpAndSettle();
      final updated = store.subscriptions.firstWhere((s) => s.id == 'sub-3');
      expect(updated.priceMinor, 2000);
      expect(updated.manualFields, isNot(contains('priceMinor')));
    },
  );

  testWidgets(
    'deep-linking first account keeps 64px platform avatar visible at top',
    (tester) async {
      // acc-chatgpt-personal is the first account card (due in 2 days < 12 days).
      await pumpApp(
        tester,
        location: '/platforms/chatgpt?account=acc-chatgpt-personal',
      );
      final scroll = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      expect(scroll.controller?.offset ?? 0, 0);

      final scrollRect = tester.getRect(find.byType(SingleChildScrollView));
      final avatarRect = tester.getRect(find.byType(PlatformAvatar).first);
      expect(avatarRect.height, 64);
      expect(avatarRect.top, greaterThanOrEqualTo(scrollRect.top));
      expect(avatarRect.bottom, lessThanOrEqualTo(scrollRect.bottom));

      final firstCard = tester.widget<AccountCard>(
        find.byType(AccountCard).first,
      );
      expect(firstCard.account.id, 'acc-chatgpt-personal');
      expect(firstCard.highlighted, isTrue);
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'deep-linking off-screen bottom account scrolls it into viewport',
    (tester) async {
      final c = await pumpApp(
        tester,
        location: '/platforms/chatgpt',
        size: const Size(390, 640),
      );
      final store = c.read(inMemoryStoreProvider);
      for (var i = 1; i <= 5; i++) {
        store.accounts.add(
          Account(
            id: 'acc-chatgpt-extra-$i',
            platformId: 'chatgpt',
            label: '额外号 $i',
            sessionKey: 'sess-extra-$i',
            localUpdatedAt: testNow,
          ),
        );
      }
      store.notify();
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(Scaffold).first);
      GoRouter.of(context).go('/platforms/chatgpt?account=acc-chatgpt-extra-5');
      await tester.pumpAndSettle();

      final scroll = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      expect(scroll.controller!.offset, greaterThan(0));

      final scrollRect = tester.getRect(find.byType(SingleChildScrollView));
      final targetRect = tester.getRect(find.text('额外号 5'));
      expect(targetRect.top, greaterThanOrEqualTo(scrollRect.top));
      expect(targetRect.bottom, lessThanOrEqualTo(scrollRect.bottom));
      await tester.pump(const Duration(seconds: 2));
    },
  );

  for (final fromSettings in [true, false]) {
    testWidgets(
      'clearing a direct secret logs out even when the page is left midway '
      '(${fromSettings ? 'saved logins' : 'account menu'})',
      (tester) async {
        final vault = _SlowVault();
        final loggedOut = <String>[];
        final c = await pumpApp(
          tester,
          readerBuilder: (store) =>
              _TrackingReaderService(store, onLogout: loggedOut.add),
          overrides: [directSecretVaultProvider.overrideWithValue(vault)],
        );
        await vault.writeSecret(
          accountId: 'acc-vpn',
          channel: ReadChannel.subUrl.wireValue,
          secret: 'https://sub.example.com/s?token=x',
        );
        c.read(inMemoryStoreProvider)
          ..platforms.add(
            const Platform(
              id: 'vpn-one',
              name: '极光节点',
              monogram: 'J',
              colorLight: '#111111',
              colorDark: '#EEEEEE',
              category: PlatformCategory.vpn,
              readChannel: ReadChannel.subUrl,
            ),
          )
          ..accounts.add(
            Account(
              id: 'acc-vpn',
              platformId: 'vpn-one',
              label: '主力机场',
              sessionKey: 'sess-vpn',
              readStatus: ReadStatus.ok,
              localUpdatedAt: testNow,
            ),
          )
          ..notify();
        GoRouter.of(tester.element(find.byType(Scaffold).first))
            .go(fromSettings ? '/settings/logins' : '/platforms/vpn-one');
        await tester.pumpAndSettle();
        if (fromSettings) {
          final clear = find.byKey(
            const ValueKey('delete_direct_secret_acc-vpn'),
          );
          await tester.scrollUntilVisible(clear, 200);
          await tester.pumpAndSettle();
          await tester.tap(clear);
        } else {
          await tester.tap(find.byTooltip('更多操作'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('清除本机凭据'));
        }
        await tester.pumpAndSettle();
        await tester.tap(find.text('清除凭据'));
        await tester.pump();
        expect(vault.deleting, isTrue);
        expect(loggedOut, isEmpty);

        await tester.pumpWidget(const SizedBox());
        vault.gate.complete();
        await tester.pump();
        expect(loggedOut, ['acc-vpn']);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a confirmed delete still runs when its row is already gone', (
    tester,
  ) async {
    final c = await pumpWidgetInApp(
      tester,
      child: const Scaffold(body: SizedBox()),
    );
    final view = await c
        .read(subscriptionRepositoryProvider)
        .watchHome()
        .first
        .then((views) => views.first);
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.dark),
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: shown,
              builder: (_, visible, _) => !visible
                  ? const SizedBox()
                  : Consumer(
                      builder: (context, ref, _) => TextButton(
                        onPressed: () =>
                            confirmAndDeleteSubscription(context, ref, view),
                        child: const Text('移除'),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('移除'));
    await tester.pumpAndSettle();
    shown.value = false;
    await tester.pump();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();

    final left = await c.read(subscriptionRepositoryProvider).watchHome().first;
    expect(
      left.map((v) => v.subscription.id),
      isNot(contains(view.subscription.id)),
    );
  });
}

class _SlowVault extends InMemoryDirectSecretVault {
  final gate = Completer<void>();
  bool deleting = false;

  @override
  Future<void> deleteSecret({
    required String accountId,
    required String channel,
  }) async {
    deleting = true;
    await gate.future;
    await super.deleteSecret(accountId: accountId, channel: channel);
  }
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
