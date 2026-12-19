import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/domain/entities/login_spec.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/features/reader/open_read_flow.dart';
import 'package:subtrack/features/reader/view/browser_login_actions.dart';
import 'package:subtrack/features/reader/view/login_view.dart';
import 'package:subtrack/features/subscriptions/view/method_choice.dart';

import '../../helpers/pump_app.dart';

const _gpt = Platform(
  id: 'chatgpt',
  name: 'ChatGPT',
  monogram: 'G',
  colorLight: '#ffffff',
  colorDark: '#000000',
  supportsWebReader: true,
  homepageUrl: 'https://other.invalid',
);
const _channel = MethodChannel('app.subtrack/deep_link');
const _login = 'https://chatgpt.com/auth/login';

void main() {
  test('only pinned public destinations and configured V2Board origins', () {
    for (final item in const {
      'chatgpt': _login,
      'claude': 'https://claude.ai/login',
      'netflix': 'https://www.netflix.com/login',
      'runninghub': 'https://www.runninghub.cn',
      'cursor': 'https://www.cursor.com',
      'midjourney': 'https://www.midjourney.com',
      'perplexity': 'https://www.perplexity.ai',
      'bilibili': 'https://www.bilibili.com',
      'spotify': 'https://www.spotify.com',
    }.entries) {
      final dest = browserDestination(_gpt.copyWith(id: item.key))!;
      expect(dest.uri.toString(), item.value);
      expect(dest.label, dest.uri.path.endsWith('/login') ? '用浏览器登录' : '打开官网');
    }
    for (final channel in [null, ReadChannel.apiKey, ReadChannel.subUrl]) {
      expect(
        browserDestination(
          _gpt.copyWith(readChannel: channel, supportsWebReader: false),
        ),
        isNull,
      );
    }
    expect(browserDestination(_gpt.copyWith(id: 'unknown')), isNull);
    final panel = _gpt.copyWith(
      isCustom: true,
      readChannel: ReadChannel.tplV2board,
      homepageUrl: 'https://panel.example.com/',
    );
    expect(
      browserDestination(panel)?.uri.toString(),
      'https://panel.example.com/#/login',
    );
    for (final invalid in [
      null,
      '',
      'http://panel.example.com',
      'https://127.0.0.1',
      'https://localhost',
      'https://panel.example.com:8080',
      'https://x@panel.example.com',
      'https://panel.example.com/start',
      'https://panel.example.com/?q=1',
      'https://panel.example.com/#/path',
    ]) {
      expect(browserDestination(panel.copyWith(homepageUrl: invalid)), isNull);
    }
  });

  testWidgets(
    'method choice opens only the official page and handles timeouts',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(_channel, (call) {
        calls.add(call);
        return Completer<bool>().future;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
      await pumpWidgetInApp(
        tester,
        child: Scaffold(
          body: MethodChoice(
            platform: _gpt,
            onRead: () => fail('browser must not read'),
            onManual: () {},
          ),
        ),
      );
      await tester.tap(find.text('用浏览器登录'));
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(calls.single.arguments, _login);
      expect(find.textContaining('未能打开浏览器'), findsOneWidget);
      expect(find.textContaining('推荐'), findsNothing);
    },
  );

  for (final desktop in [false, true]) {
    testWidgets(
      'outside native view: actionable feedback, resume and explicit read desktop=$desktop',
      (tester) async {
        final messenger = tester.binding.defaultBinaryMessenger;
        final calls = <MethodCall>[];
        messenger.setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          return calls.length > 1;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
        late ValueChanged<String> status, blocked;
        late ValueChanged<Uri> url;
        var manual = 0, read = 0, retries = 0;
        await pumpWidgetInApp(
          tester,
          size: desktop ? const Size(1180, 760) : const Size(320, 568),
          platform: desktop ? TargetPlatform.macOS : TargetPlatform.iOS,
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
                status = onNavigationStatus!;
                blocked = onBlockedThirdPartyAuth!;
                url = onUrl;
                return const SizedBox.expand(key: ValueKey('page'));
              },
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 520,
                height: 640,
                child: LoginView(
                  platform: _gpt,
                  spec: LoginSpec(
                    sessionKey: 'fixture',
                    loginUrl: Uri.parse(_login),
                    allowedHosts: const ['chatgpt.com'],
                    isLoggedIn: (_) => true,
                  ),
                  onCancel: () {},
                  onTryRead: () => read++,
                  onRelogin: () => retries++,
                  onManual: () => manual++,
                ),
              ),
            ),
          ),
        );
        for (final path in ['/auth/login', '/', '/welcome', '/home', '/']) {
          url(Uri.https('chatgpt.com', path));
        }
        await tester.pump(const Duration(seconds: 2));
        expect(read, 0);
        for (final pair in const {
          'blocked': '站外',
          'timeout': '超时',
          'failed': '加载失败',
          'blank': '未加载内容',
        }.entries) {
          status(pair.key);
          await tester.pumpAndSettle();
          expect(find.textContaining(pair.value), findsOneWidget);
          await tester.tap(find.text('重试'));
        }
        expect(retries, 4);
        for (final host in const [
          'appleid.apple.com',
          'login.live.com',
          'accounts.google.com',
        ]) {
          blocked(host);
          await tester.pumpAndSettle();
          expect(find.textContaining('内嵌网页无法继续'), findsOneWidget);
          expect(
            tester.getBottomLeft(find.text('用浏览器登录')).dy,
            lessThan(tester.getTopLeft(find.byKey(const ValueKey('page'))).dy),
          );
        }
        await tester.tap(find.text('用浏览器登录'));
        await tester.pumpAndSettle();
        expect(find.textContaining('未能打开浏览器'), findsOneWidget);
        await tester.tap(find.text('用浏览器登录'));
        await tester.pumpAndSettle();
        expect(calls.map((c) => c.arguments), [_login, _login]);
        expect(calls.first.method, 'openExternalUrl');
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('未能打开浏览器'), findsNothing);
        expect(find.textContaining('浏览器登录不会自动连接'), findsOneWidget);
        expect(read, 0);
        await tester.tap(find.text('手动填写'));
        expect(manual, 1);
        expect(read, 0);
        await tester.tap(find.text('尝试读取'));
        expect(read, 1);
      },
    );
  }

  testWidgets(
    'new account can switch to manual and cancel without an orphan or sibling selection',
    (tester) async {
      final container = await pumpApp(tester, location: '/subscriptions/new');
      final store = container.read(inMemoryStoreProvider);
      final before = store.accounts.toList();
      final subs = store.subscriptions.toList();
      await tester.tap(find.text('ChatGPT'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('在应用内登录并尝试读取'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '离线测试');
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(find.text('继续登录')).dy, lessThan(844 - 320));
      await tester.tap(find.text('继续登录'));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(store.accounts, hasLength(before.length + 1));
      await tester.tap(find.text('手动填写'));
      await tester.pumpAndSettle();
      expect(store.accounts, before);
      expect(find.text('离线测试'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('editor_back_button')));
      await tester.pumpAndSettle();
      expect(find.text('添加 ChatGPT'), findsOneWidget);
      expect(store.accounts, before);
      expect(store.subscriptions, subs);
    },
  );
  testWidgets(
    'existing account switches to its own subscription without duplication',
    (tester) async {
      final container = await pumpWidgetInApp(
        tester,
        child: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(
                openReadFlow(
                  context,
                  platformId: 'chatgpt',
                  accountId: 'acc-chatgpt-personal',
                  relogin: true,
                ),
              ),
              child: const Text('重连'),
            ),
          ),
        ),
      );
      final store = container.read(inMemoryStoreProvider);
      final before = store.accounts.toList();
      final subs = store.subscriptions.toList();
      await tester.tap(find.text('重连'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('手动填写'));
      await tester.pumpAndSettle();
      expect(find.text('编辑订阅'), findsOneWidget);
      expect(find.text('20'), findsWidgets);
      expect(store.accounts, before);
      expect(store.subscriptions, subs);
    },
  );
  testWidgets(
    'browser from method choice returns without picking a sibling or persisting a record',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_channel, (call) async => true);
      addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
      final container = await pumpApp(tester, location: '/subscriptions/new');
      final store = container.read(inMemoryStoreProvider);
      final before = store.accounts.toList();
      await tester.tap(find.text('ChatGPT'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('用浏览器登录'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('手动填写'));
      await tester.pumpAndSettle();
      expect(find.text('新账号'), findsOneWidget);
      expect(store.accounts, before);
    },
  );
}
