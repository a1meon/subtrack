import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:session_webview/session_webview.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reader_service.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reminder_service.dart';
import 'package:subtrack/domain/entities/login_spec.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/features/reader/login_web_view.dart';
import 'package:subtrack/features/reader/view/fake_login_web_view.dart';
import 'package:subtrack/features/reader/view/read_flow_page.dart';
import 'package:subtrack/features/settings/reminder_controller.dart';

import '../../helpers/pump_app.dart';

void main() {
  Future<ProviderContainer> openRead(
    WidgetTester tester,
    String readLocation, {
    FakeReadOutcome readOutcome = FakeReadOutcome.ok,
    List<Object> overrides = const [],
  }) async {
    final c = await pumpApp(
      tester,
      location: '/platforms/claude',
      readOutcome: readOutcome,
      overrides: overrides,
    );
    final context = tester.element(find.byType(Scaffold).first);
    // Push the read flow on top of platform detail, matching real navigation.
    // ignore: unawaited_futures
    GoRouter.of(context).push(readLocation);
    await tester.pumpAndSettle();
    return c;
  }

  testWidgets(
    'new account happy path: intro -> login -> reading -> confirm -> save',
    (tester) async {
      final c = await openRead(tester, '/read?platform=claude');

      expect(find.text('连接 Claude'), findsWidgets);
      await tester.enterText(find.byType(TextField), '测试号');
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续登录'));
      await tester.pumpAndSettle();

      // Single-layer V2.1 editorial top bar shows platform, host, and back
      // without the removed persistent shield strip.
      expect(find.text('连接 Claude'), findsOneWidget);
      expect(find.text('claude.ai'), findsOneWidget);
      expect(find.text('返回'), findsOneWidget);
      expect(find.text('在此登录不会把密码发给 SubTrack'), findsNothing);

      // The URL only triggers a read; the page moves on by itself once the
      // reader returned subscription data, without another tap.
      expect(find.textContaining('登录后会自动读取'), findsOneWidget);
      await tester.tap(find.text('登录'));
      await tester.pump();
      expect(find.text('确认读取结果'), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('确认读取结果'), findsOneWidget);
      expect(find.text('Plus'), findsOneWidget);

      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();

      final store = c.read(inMemoryStoreProvider);
      expect(store.accounts.any((a) => a.label == '测试号'), isTrue);
      final acc = store.accounts.firstWhere((a) => a.label == '测试号');
      expect(store.subscriptions.any((s) => s.accountId == acc.id), isTrue);
    },
  );

  testWidgets('a blank note takes the signed-in account name', (tester) async {
    final c = await openRead(tester, '/read?platform=claude');
    await tester.tap(find.text('继续登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('登录'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('demo@example.com'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    final store = c.read(inMemoryStoreProvider);
    expect(
      store.accounts.where((a) => a.label == 'demo@example.com'),
      hasLength(1),
    );
  });

  testWidgets('automatic read without a session leaves the login page up', (
    tester,
  ) async {
    await openRead(
      tester,
      '/read?platform=claude&account=acc-claude&relogin=1',
      readOutcome: FakeReadOutcome.needsLogin,
    );
    await tester.tap(find.text('登录'));
    // First read plus both retries.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('claude.ai'), findsOneWidget);
    expect(find.text('登录没有完成'), findsNothing);
    expect(find.text('尝试读取'), findsOneWidget);
  });

  testWidgets('automatic read reports a missing plan without leaving', (
    tester,
  ) async {
    await openRead(
      tester,
      '/read?platform=claude&account=acc-claude&relogin=1',
      readOutcome: FakeReadOutcome.noSubscription,
    );
    await tester.tap(find.text('登录'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('claude.ai'), findsOneWidget);
    expect(find.textContaining('没有读到付费订阅'), findsOneWidget);
  });

  testWidgets('new account label is prefilled, so one tap reaches the login', (
    tester,
  ) async {
    await openRead(tester, '/read?platform=claude');
    await tester.tap(find.text('继续登录'));
    await tester.pumpAndSettle();
    expect(find.text('claude.ai'), findsOneWidget);
  });

  testWidgets('an interrupted login is resumed, not duplicated', (
    tester,
  ) async {
    final c = await openRead(tester, '/read?platform=claude');
    final accounts = c.read(accountRepositoryProvider);
    Navigator.of(tester.element(find.text('继续登录'))).pop();
    await tester.pumpAndSettle();
    final left = await accounts.create(platformId: 'claude', label: '默认账号');
    final store = c.read(inMemoryStoreProvider);
    final before = store.accounts.length;
    final context = tester.element(find.byType(Scaffold).first);
    // ignore: unawaited_futures
    GoRouter.of(context).push('/read?platform=claude');
    await tester.pumpAndSettle();
    await tester.tap(find.text('继续登录'));
    await tester.pumpAndSettle();
    expect(find.text('claude.ai'), findsOneWidget);
    expect(store.accounts.length, before);
    expect(store.accounts.any((a) => a.id == left.id), isTrue);
  });

  testWidgets('new subscription keeps the billing cycle picked on confirm', (
    tester,
  ) async {
    final c = await openRead(tester, '/read?platform=claude');
    await tester.enterText(find.byType(TextField), '年付号');
    await tester.pumpAndSettle();
    await tester.tap(find.text('继续登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('登录'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('每年'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    final store = c.read(inMemoryStoreProvider);
    final id = store.accounts.firstWhere((a) => a.label == '年付号').id;
    expect(
      store.subscriptions.firstWhere((s) => s.accountId == id).cycle,
      BillingCycle.yearly,
    );
  });

  testWidgets('partial read allows saving with unknown price', (tester) async {
    final c = await openRead(
      tester,
      '/read?platform=claude&account=acc-claude&relogin=1',
      readOutcome: FakeReadOutcome.partial,
    );

    // relogin=1 skips intro and goes straight to login view.
    expect(find.text('claude.ai'), findsOneWidget);
    await tester.tap(find.text('尝试读取'));
    await tester.pumpAndSettle();

    expect(find.text('确认读取结果'), findsOneWidget);
    expect(find.text('未读取到'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final s = c
        .read(inMemoryStoreProvider)
        .subscriptions
        .firstWhere((s) => s.accountId == 'acc-claude');
    expect(s.planName, 'Plus');
  });

  testWidgets('noSubscription error state can keep the created account', (
    tester,
  ) async {
    final c = await openRead(
      tester,
      '/read?platform=claude',
      readOutcome: FakeReadOutcome.noSubscription,
    );

    await tester.enterText(find.byType(TextField), '空号');
    await tester.pumpAndSettle();
    await tester.tap(find.text('继续登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('尝试读取'));
    await tester.pumpAndSettle();

    expect(find.text('没有付费订阅'), findsOneWidget);
    expect(find.text('这个账号目前没有付费订阅'), findsOneWidget);
    expect(find.text('仍保存账号'), findsOneWidget);
    await tester.tap(find.text('仍保存账号'));
    await tester.pumpAndSettle();

    final store = c.read(inMemoryStoreProvider);
    expect(store.accounts.any((a) => a.label == '空号'), isTrue);
  });

  testWidgets('failure states: needsLogin, ruleError, unsupported, timeout', (
    tester,
  ) async {
    Future<void> runOutcome(FakeReadOutcome outcome) async {
      await openRead(
        tester,
        '/read?platform=claude&account=acc-claude&relogin=1',
        readOutcome: outcome,
      );
      await tester.tap(find.text('尝试读取'));
      await tester.pumpAndSettle();
    }

    await runOutcome(FakeReadOutcome.needsLogin);
    expect(find.text('登录没有完成'), findsOneWidget);
    await tester.tap(find.text('重新登录'));
    await tester.pumpAndSettle();
    expect(find.text('claude.ai'), findsOneWidget);

    await runOutcome(FakeReadOutcome.ruleError);
    expect(find.text('暂时无法自动读取'), findsOneWidget);
    expect(find.text('手动填写（推荐）'), findsOneWidget);

    await runOutcome(FakeReadOutcome.unsupported);
    expect(find.text('暂不支持自动读取'), findsOneWidget);

    await runOutcome(FakeReadOutcome.timeout);
    expect(find.text('连接超时'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });

  testWidgets('third-party login shows warning strip', (tester) async {
    await openRead(
      tester,
      '/read?platform=claude&account=acc-claude&relogin=1',
    );
    await tester.tap(find.text('使用 Google 账号登录'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Google 不能在应用内登录。'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('手动填写'), findsOneWidget);
  });

  testWidgets(
    'hide intro persists in DeviceSettingsStore and skips next time',
    (tester) async {
      final c = await openRead(
        tester,
        '/read?platform=claude&account=acc-claude',
      );
      expect(find.text('下次连接 Claude 时不再显示'), findsOneWidget);
      await tester.tap(find.text('下次连接 Claude 时不再显示'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续登录'));
      await tester.pumpAndSettle();

      final hidden = await c
          .read(deviceSettingsStoreProvider)
          .watchJson(readIntroHiddenKey)
          .first;
      expect(hidden?['platforms'], contains('claude'));
    },
  );

  test(
    'loginWebViewBuilder uses real SessionWebView unless fake-data mode',
    () {
      final realContainer = ProviderContainer(
        overrides: [useFakeDataProvider.overrideWithValue(false)],
      );
      addTearDown(realContainer.dispose);
      final fakeContainer = ProviderContainer(
        overrides: [useFakeDataProvider.overrideWithValue(true)],
      );
      addTearDown(fakeContainer.dispose);

      expect(
        realContainer.read(loginWebViewBuilderProvider),
        same(sessionLoginWebView),
      );
      expect(
        fakeContainer.read(loginWebViewBuilderProvider),
        same(fakeLoginWebView),
      );
    },
  );

  testWidgets('sessionLoginWebView wires LoginSpec to B5 SessionWebView', (
    tester,
  ) async {
    final spec = LoginSpec(
      sessionKey: 'session-123',
      loginUrl: Uri.parse('https://claude.ai/login'),
      allowedHosts: const ['claude.ai', '*.anthropic.com'],
      isLoggedIn: (u) => u.path == '/home',
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) => sessionLoginWebView(context, spec, (_) {}),
        ),
      ),
    );
    final view = tester.widget<SessionWebView>(find.byType(SessionWebView));
    expect(view.sessionKey, 'session-123');
    expect(view.initialUrl, Uri.parse('https://claude.ai/login'));
    expect(view.allowedHosts, ['claude.ai', '*.anthropic.com']);
  });

  testWidgets(
    'first web-reader save requests notification permission; existing update does not',
    (tester) async {
      final spy = _SpyReminderService(permissionGranted: false);
      final c = await openRead(
        tester,
        '/read?platform=claude',
        overrides: [reminderServiceProvider.overrideWithValue(spy)],
      );

      await tester.enterText(find.byType(TextField), '首个读取号');
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续登录'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('尝试读取'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();

      expect(spy.ensureCalls, 1);
      expect(c.read(notificationPermissionProvider), isFalse);

      // Updating an existing subscription via relogin does not prompt again.
      final spy2 = _SpyReminderService(permissionGranted: false);
      await openRead(
        tester,
        '/read?platform=claude&account=acc-claude&relogin=1',
        overrides: [reminderServiceProvider.overrideWithValue(spy2)],
      );
      await tester.tap(find.text('尝试读取'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(spy2.ensureCalls, 0);
    },
  );
}

class _SpyReminderService extends InMemoryReminderService {
  _SpyReminderService({super.permissionGranted});

  int ensureCalls = 0;

  @override
  Future<bool> ensurePermission() async {
    ensureCalls++;
    return super.ensurePermission();
  }
}
