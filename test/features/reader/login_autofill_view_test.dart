import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:session_webview/session_webview.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_credential_vault.dart';
import 'package:subtrack/domain/entities/login_spec.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/features/reader/view/login_view.dart';
import 'package:subtrack/reader/login_autofill_bridge.dart';

import '../../helpers/pump_app.dart';

class _FakeWebViewClient extends SessionWebViewClient {
  final List<(int, String, String, String)> filledCalls = [];

  @override
  Future<bool> fillCredential({
    required int viewId,
    required String expectedOrigin,
    required String username,
    required String password,
  }) async {
    filledCalls.add((viewId, expectedOrigin, username, password));
    return true;
  }
}

/// Pumps a [LoginView] and hands its web view callbacks to [onReady].
Future<void> _pumpLogin(
  WidgetTester tester, {
  required InMemoryCredentialVault vault,
  required Platform platform,
  required LoginSpec spec,
  required VoidCallback onTryRead,
  required void Function(
    ValueChanged<Uri> url,
    void Function(String, String, String) submit,
    ValueChanged<int> created,
    void Function(String, bool) form,
  )
  onReady,
  LoginAutofillBridge? bridge,
  VoidCallback? onAutoRead,
}) async {
  late ValueChanged<Uri> url;
  late void Function(String, String, String) submit;
  late ValueChanged<int> created;
  late void Function(String, bool) form;
  await pumpWidgetInApp(
    tester,
    overrides: [credentialVaultProvider.overrideWithValue(vault)],
    loginWebViewBuilder:
        (
          context,
          s,
          onUrl, {
          onViewCreated,
          onNavigationStatus,
          onBlockedThirdPartyAuth,
          onLoginFormDetected,
          onCredentialSubmitted,
        }) {
          url = onUrl;
          submit = onCredentialSubmitted!;
          created = onViewCreated!;
          form = onLoginFormDetected!;
          return const SizedBox();
        },
    child: Scaffold(
      body: LoginView(
        platform: platform,
        spec: spec,
        autofillBridge: bridge,
        onCancel: () {},
        onTryRead: onTryRead,
        onAutoRead: onAutoRead,
        onRelogin: () {},
        onManual: () {},
      ),
    ),
  );
  onReady(url, submit, created, form);
}

void main() {
  const platform = Platform(
    id: 'chatgpt',
    name: 'ChatGPT',
    monogram: 'G',
    colorLight: '#10A37F',
    colorDark: '#10A37F',
    category: PlatformCategory.aiTools,
    supportsWebReader: true,
  );
  final spec = LoginSpec(
    loginUrl: Uri.parse('https://chatgpt.com/auth/login'),
    sessionKey: 'sess-chatgpt',
    allowedHosts: const ['chatgpt.com', 'auth.openai.com'],
    isLoggedIn: (u) => u.host == 'chatgpt.com' && u.query == 'logged_in=1',
  );

  testWidgets('landing on the home page reads; sign-in pages do not', (
    tester,
  ) async {
    var reads = 0;
    late ValueChanged<Uri> go;
    await _pumpLogin(
      tester,
      vault: InMemoryCredentialVault(clock: FixedClock(testNow)),
      platform: platform,
      spec: spec,
      onTryRead: () {},
      onAutoRead: () => reads++,
      onReady: (url, _, _, _) => go = url,
    );
    for (final page in [
      'https://chatgpt.com/auth/login',
      'https://auth.openai.com/log-in/password',
      'https://auth.openai.com/email-verification',
    ]) {
      go(Uri.parse(page));
      await tester.pump(const Duration(seconds: 2));
      expect(reads, 0, reason: page);
    }
    go(Uri.parse('https://chatgpt.com/'));
    await tester.pump(const Duration(seconds: 2));
    expect(reads, 1);
    await tester.pumpWidget(const SizedBox());
  });

  group('LoginView — W1 autofill bridge & OAuth guidance', () {
    testWidgets(
      'autoSaveOnSubmit is false: vault stays empty until user taps 保存, and 暂不 or dispose discards draft',
      (tester) async {
        final vault = InMemoryCredentialVault(clock: FixedClock(testNow));
        void Function(String, String, String)? emitSubmit;
        void Function(String)? emitBlocked;

        await pumpWidgetInApp(
          tester,
          overrides: [credentialVaultProvider.overrideWithValue(vault)],
          loginWebViewBuilder:
              (
                context,
                s,
                onUrl, {
                onViewCreated,
                onNavigationStatus,
                onBlockedThirdPartyAuth,
                onLoginFormDetected,
                onCredentialSubmitted,
              }) {
                emitSubmit = onCredentialSubmitted;
                emitBlocked = onBlockedThirdPartyAuth;
                return const SizedBox(key: ValueKey('mock_webview'));
              },
          child: Scaffold(
            body: LoginView(
              platform: platform,
              spec: spec,
              accountId: 'acc-1',
              onCancel: () {},
              onTryRead: () {},
              onRelogin: () {},
              onManual: () {},
            ),
          ),
        );

        // 1. Restricted third-party OAuth guidance banner appears and dismisses.
        emitBlocked!.call('accounts.google.com');
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('blocked_oauth_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('Google 不能在应用内登录。'), findsOneWidget);
        await tester.tap(find.byTooltip('关闭提示'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('blocked_oauth_banner')),
          findsNothing,
        );

        // 2. Credential submission stages draft WITHOUT writing to vault.
        emitSubmit!.call(
          'https://chatgpt.com',
          'alice@example.com',
          'TopSecret#123',
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('credential_save_bar')),
          findsOneWidget,
        );
        expect(find.text('保存登录密码到本机钥匙串？'), findsOneWidget);
        // Never leak plaintext password to UI.
        expect(find.textContaining('TopSecret#123'), findsNothing);
        // Vault MUST still be empty before tapping 保存!
        expect(await vault.listAll(), isEmpty);

        // 3. Tapping 暂不 discards draft; vault stays empty.
        await tester.tap(find.text('暂不'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('credential_save_bar')), findsNothing);
        expect(await vault.listAll(), isEmpty);

        // 4. Submit again and tap 保存 -> writes to vault and transitions to ✓ 已保存.
        emitSubmit!.call(
          'https://chatgpt.com',
          'alice@example.com',
          'TopSecret#123',
        );
        await tester.pumpAndSettle();
        expect(await vault.listAll(), isEmpty);

        await tester.tap(find.text('保存'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final saved = await vault.listAll();
        expect(saved, hasLength(1));
        expect(saved.first.origin, 'https://chatgpt.com');
        expect(saved.first.username, 'alice@example.com');
        expect(find.text('✓ 已保存'), findsOneWidget);

        // Let the 1400ms auto-dismiss timer settle so no pending timer remains.
        await tester.pump(const Duration(milliseconds: 1600));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('credential_save_bar')), findsNothing);
      },
    );

    testWidgets(
      'closing LoginView without tapping 保存 discards pending draft without writing to vault',
      (tester) async {
        final vault = InMemoryCredentialVault(clock: FixedClock(testNow));
        void Function(String, String, String)? emitSubmit;

        await pumpWidgetInApp(
          tester,
          overrides: [credentialVaultProvider.overrideWithValue(vault)],
          loginWebViewBuilder:
              (
                context,
                s,
                onUrl, {
                onViewCreated,
                onNavigationStatus,
                onBlockedThirdPartyAuth,
                onLoginFormDetected,
                onCredentialSubmitted,
              }) {
                emitSubmit = onCredentialSubmitted;
                return const SizedBox();
              },
          child: Scaffold(
            body: LoginView(
              platform: platform,
              spec: spec,
              onCancel: () {},
              onTryRead: () {},
              onRelogin: () {},
              onManual: () {},
            ),
          ),
        );

        emitSubmit!.call(
          'https://chatgpt.com',
          'unsaved@example.com',
          'NeverSaved!99',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('credential_save_bar')),
          findsOneWidget,
        );

        // Unmount LoginView directly without clicking 保存.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        expect(await vault.listAll(), isEmpty);
      },
    );

    testWidgets(
      'auto-fills single saved credential and offers multi-account switcher when multiple exist',
      (tester) async {
        final vault = InMemoryCredentialVault(clock: FixedClock(testNow));
        await vault.saveOrUpdate(
          origin: 'https://chatgpt.com',
          username: 'work@example.com',
          password: 'WorkPassword!',
          accountId: 'acc-work',
        );
        await vault.saveOrUpdate(
          origin: 'https://chatgpt.com',
          username: 'personal@example.com',
          password: 'PersonalPassword!',
          accountId: 'acc-personal',
        );

        final fakeClient = _FakeWebViewClient();
        final bridge = LoginAutofillBridge(
          vault: vault,
          client: fakeClient,
          accountId: 'acc-work',
          autoSaveOnSubmit: false,
        );
        addTearDown(bridge.dispose);

        void Function(int)? emitCreated;
        void Function(String, bool)? emitFormDetected;

        await pumpWidgetInApp(
          tester,
          overrides: [credentialVaultProvider.overrideWithValue(vault)],
          loginWebViewBuilder:
              (
                context,
                s,
                onUrl, {
                onViewCreated,
                onNavigationStatus,
                onBlockedThirdPartyAuth,
                onLoginFormDetected,
                onCredentialSubmitted,
              }) {
                emitCreated = onViewCreated;
                emitFormDetected = onLoginFormDetected;
                return const SizedBox();
              },
          child: Scaffold(
            body: LoginView(
              platform: platform,
              spec: spec,
              accountId: 'acc-work',
              autofillBridge: bridge,
              onCancel: () {},
              onTryRead: () {},
              onRelogin: () {},
              onManual: () {},
            ),
          ),
        );

        emitCreated!.call(42);
        emitFormDetected!.call('https://chatgpt.com', true);
        await tester.pumpAndSettle();

        // Preferred account auto-filled and switcher displays both accounts.
        expect(
          find.byKey(const ValueKey('credential_autofill_bar')),
          findsOneWidget,
        );
        expect(find.text('已自动填入 work@example.com'), findsOneWidget);
        expect(find.text('personal@example.com'), findsOneWidget);
        expect(find.textContaining('WorkPassword!'), findsNothing);
        expect(fakeClient.filledCalls, hasLength(1));
        expect(fakeClient.filledCalls.first.$3, 'work@example.com');

        // Tap second account chip to switch credentials.
        await tester.tap(find.text('personal@example.com'));
        await tester.pumpAndSettle();
        expect(fakeClient.filledCalls, hasLength(2));
        expect(fakeClient.filledCalls.last.$3, 'personal@example.com');
        expect(find.text('已自动填入 personal@example.com'), findsOneWidget);
      },
    );

    testWidgets(
      'detected login waits for the save bar; 暂不 continues without saving',
      (tester) async {
        final vault = InMemoryCredentialVault(clock: FixedClock(testNow));
        var continued = 0;
        late void Function(String, String, String) emitSubmit;
        late ValueChanged<Uri> emitUrl;
        await _pumpLogin(
          tester,
          vault: vault,
          platform: platform,
          spec: spec,
          onTryRead: () => continued++,
          onReady: (url, submit, _, _) {
            emitUrl = url;
            emitSubmit = submit;
          },
        );

        emitSubmit('https://chatgpt.com', 'a@example.com', 'Secret#1');
        emitUrl(Uri.parse('https://chatgpt.com/?logged_in=1'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 30));

        // Still on the page with the question open, nothing written.
        expect(continued, 0);
        expect(find.byKey(const ValueKey('credential_save_bar')), findsOne);
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const ValueKey('login_view_finish_button')),
              )
              .onPressed,
          isNull,
        );
        expect(await vault.listAll(), isEmpty);

        await tester.tap(find.text('暂不'));
        await tester.pump(const Duration(seconds: 1));
        expect(continued, 0);
        await tester.tap(find.text('尝试读取'));
        expect(continued, 1);
        expect(await vault.listAll(), isEmpty);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('a draft captured just after login detection also waits; '
        '保存 stores it, then allows explicit reading', (tester) async {
      final vault = InMemoryCredentialVault(clock: FixedClock(testNow));
      var continued = 0;
      late void Function(String, String, String) emitSubmit;
      late ValueChanged<Uri> emitUrl;
      await _pumpLogin(
        tester,
        vault: vault,
        platform: platform,
        spec: spec,
        onTryRead: () => continued++,
        onReady: (url, submit, _, _) {
          emitUrl = url;
          emitSubmit = submit;
        },
      );

      emitUrl(Uri.parse('https://chatgpt.com/?logged_in=1'));
      await tester.pump(const Duration(milliseconds: 300));
      emitSubmit('https://chatgpt.com', 'a@example.com', 'Secret#1');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(continued, 0);

      await tester.tap(find.text('保存'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(await vault.listAll(), hasLength(1));
      expect(continued, 0);
      await tester.tap(find.text('尝试读取'));
      expect(continued, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('resubmitting the filled login does not ask again; a changed '
        'password does', (tester) async {
      final vault = InMemoryCredentialVault(clock: FixedClock(testNow));
      await vault.saveOrUpdate(
        origin: 'https://chatgpt.com',
        username: 'a@example.com',
        password: 'Secret#1',
      );
      final bridge = LoginAutofillBridge(
        vault: vault,
        client: _FakeWebViewClient(),
        autoSaveOnSubmit: false,
      );
      addTearDown(bridge.dispose);
      late void Function(String, String, String) emitSubmit;
      await _pumpLogin(
        tester,
        vault: vault,
        platform: platform,
        spec: spec,
        bridge: bridge,
        onTryRead: () {},
        onReady: (_, submit, created, form) {
          emitSubmit = submit;
          created(1);
          form('https://chatgpt.com', true);
        },
      );
      await tester.pumpAndSettle();
      expect(find.text('已自动填入 a@example.com'), findsOneWidget);

      emitSubmit('https://chatgpt.com', 'a@example.com', 'Secret#1');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('credential_save_bar')), findsNothing);

      emitSubmit('https://chatgpt.com', 'a@example.com', 'Changed#2');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('credential_save_bar')), findsOneWidget);
    });

    testWidgets('a failed Keychain save says so and continues', (tester) async {
      final vault = InMemoryCredentialVault(
        clock: FixedClock(testNow),
        available: false,
      );
      var continued = 0;
      late void Function(String, String, String) emitSubmit;
      late ValueChanged<Uri> emitUrl;
      await _pumpLogin(
        tester,
        vault: vault,
        platform: platform,
        spec: spec,
        onTryRead: () => continued++,
        onReady: (url, submit, _, _) {
          emitUrl = url;
          emitSubmit = submit;
        },
      );
      emitSubmit('https://chatgpt.com', 'a@example.com', 'Secret#1');
      emitUrl(Uri.parse('https://chatgpt.com/?logged_in=1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('没有保存'), findsOneWidget);
      expect(continued, 0);
      await tester.tap(find.text('尝试读取'));
      expect(continued, 1);
      await tester.pumpAndSettle();
    });
  });
}
