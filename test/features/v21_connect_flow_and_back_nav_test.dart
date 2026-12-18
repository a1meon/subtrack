import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/theme/app_tokens.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_account_repository.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reader_service.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/read_result.dart';
import 'package:subtrack/domain/entities/subscription_snapshot.dart';
import 'package:subtrack/features/reader/view/login_view.dart';
import 'package:subtrack/features/reader/view/read_confirm_view.dart';
import 'package:subtrack/features/reader/view/read_flow_page.dart';
import 'package:subtrack/features/reader/view/reading_view.dart';
import 'package:subtrack/features/subscriptions/view/method_choice.dart';
import 'package:subtrack/features/subscriptions/view/platform_picker.dart';
import 'package:subtrack/features/subscriptions/view/subscription_form.dart';
import 'package:subtrack/shared/widgets/app_card.dart';

import '../helpers/pump_app.dart';

/// Fake WebView controller whose [close] / [cancel] deliberately never
/// completes, simulating a hung native WKWebView / MethodChannel.
class _SlowWebViewController {
  int closeCalls = 0;
  final Completer<void> _neverCompletes = Completer<void>();

  Future<void> close() {
    closeCalls++;
    return _neverCompletes.future;
  }

  Future<void> cancel() => close();
}

/// Fake WebView widget that invokes [_SlowWebViewController.close] on dispose.
class _SlowFakeWebView extends StatefulWidget {
  const _SlowFakeWebView({required this.controller});

  final _SlowWebViewController controller;

  @override
  State<_SlowFakeWebView> createState() => _SlowFakeWebViewState();
}

class _SlowFakeWebViewState extends State<_SlowFakeWebView> {
  @override
  void dispose() {
    unawaited(widget.controller.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      key: ValueKey('slow_fake_webview'),
      color: Color(0xFF101014),
      child: Center(child: Text('模拟慢网页加载中…')),
    );
  }
}

/// Account repository whose [delete] never completes (simulating a blocked
/// native `WKWebsiteDataStore.remove` / `SessionWebViewClient.clear`).
class _HangingDeleteAccountRepo extends InMemoryAccountRepository {
  _HangingDeleteAccountRepo(super.store);

  int deleteCalls = 0;
  final Completer<void> _neverCompletes = Completer<void>();

  @override
  Future<void> delete(String accountId) {
    deleteCalls++;
    return _neverCompletes.future;
  }
}

/// Reader service whose [refresh] never completes (simulating slow network).
class _HangingRefreshReaderService extends InMemoryReaderService {
  _HangingRefreshReaderService(super.store);

  final Completer<ReadResult> _neverCompletes = Completer<ReadResult>();

  @override
  Future<ReadResult> refresh(String accountId) => _neverCompletes.future;
}

void main() {
  const manualPlatform = Platform(
    id: 'netflix_manual',
    name: 'Netflix',
    monogram: 'N',
    colorLight: '#E50914',
    colorDark: '#E50914',
    category: PlatformCategory.video,
    supportsWebReader: false,
  );

  const vpnDirectPlatform = Platform(
    id: 'vpn_direct',
    name: '极光节点',
    monogram: 'J',
    colorLight: '#2563EB',
    colorDark: '#60A5FA',
    category: PlatformCategory.vpn,
    readChannel: ReadChannel.subUrl,
    supportsWebReader: false,
  );

  group('V2.1 Connect Flow & Back Navigation', () {
    testWidgets(
      '1. Add-subscription back navigation chain: PlatformPicker <-> MethodChoice <-> SubscriptionForm & Custom sub-view',
      (tester) async {
        final container = await pumpApp(tester, size: const Size(393, 844));
        container.read(inMemoryStoreProvider)
          ..platforms.addAll(const [manualPlatform, vpnDirectPlatform])
          ..notify();
        await tester.pumpAndSettle();

        // Open add-subscription sheet from home `+`.
        await tester.tap(find.byTooltip('添加订阅'));
        await tester.pumpAndSettle();
        expect(find.byType(PlatformPicker), findsOneWidget);
        expect(find.text('取消'), findsOneWidget);
        expect(find.byKey(const ValueKey('editor_back_button')), findsNothing);

        // 1a. Pick auto-read platform (ChatGPT) -> MethodChoice -> tap `‹ 返回` -> PlatformPicker.
        await tester.tap(find.text('ChatGPT').last);
        await tester.pumpAndSettle();
        expect(find.byType(MethodChoice), findsOneWidget);
        expect(find.text('登录并自动读取'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('editor_back_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('editor_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(PlatformPicker), findsOneWidget);
        expect(find.text('放弃修改？'), findsNothing);

        // 1b. Pick ChatGPT -> MethodChoice -> 手动填写 -> SubscriptionForm -> `‹ 返回` -> MethodChoice -> `‹ 返回` -> PlatformPicker.
        await tester.tap(find.text('ChatGPT').last);
        await tester.pumpAndSettle();
        expect(find.byType(MethodChoice), findsOneWidget);

        await tester.tap(find.text('手动填写'));
        await tester.pumpAndSettle();
        expect(find.byType(SubscriptionForm), findsOneWidget);
        expect(
          find.byKey(const ValueKey('editor_back_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('editor_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(MethodChoice), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('editor_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(PlatformPicker), findsOneWidget);

        // 1c. Pick manual-only platform (Netflix) -> SubscriptionForm directly -> `‹ 返回` -> PlatformPicker.
        await tester.scrollUntilVisible(
          find.text('Netflix'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('Netflix'));
        await tester.pumpAndSettle();
        expect(find.byType(SubscriptionForm), findsOneWidget);
        expect(
          find.byKey(const ValueKey('editor_back_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('editor_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(PlatformPicker), findsOneWidget);

        // 1d. Tap `+ 添加自定义订阅…` -> top-left shows `‹ 返回` -> returns to PlatformPicker list.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('add_custom_platform_entry')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(
          find.byKey(const ValueKey('add_custom_platform_entry')),
        );
        await tester.pumpAndSettle();
        expect(find.text('添加自定义订阅'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('editor_back_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('editor_back_button')));
        await tester.pumpAndSettle();
        expect(find.text('搜索平台'), findsOneWidget);
        expect(find.text('取消'), findsOneWidget);

        // 1e. Direct-secret flow from MethodChoice -> `‹ 返回` returns to MethodChoice.
        await tester.tap(find.text('极光节点'));
        await tester.pumpAndSettle();
        expect(find.byType(MethodChoice), findsOneWidget);
        await tester.tap(find.text('配置订阅链接并自动读取'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('direct_secret_back_button')),
          findsOneWidget,
        );
        expect(find.text('连接并读取'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('direct_secret_back_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(MethodChoice), findsOneWidget);

        // System back (maybePop) on MethodChoice steps back to PlatformPicker instead of trapping.
        final editorCtx = tester.element(find.byType(MethodChoice));
        await Navigator.of(editorCtx).maybePop();
        await tester.pumpAndSettle();
        expect(find.byType(PlatformPicker), findsOneWidget);

        // At Step 1, tapping 取消 closes the sheet back to Home.
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
        expect(find.byType(PlatformPicker), findsNothing);
      },
    );

    testWidgets(
      '2. Home empty state "连接 ChatGPT / Claude / RunningHub 自动读取" back navigation to picker and home',
      (tester) async {
        final container = await pumpApp(tester, size: const Size(393, 844));
        // Clear subscriptions while keeping built-in platforms so empty state renders.
        final store = container.read(inMemoryStoreProvider);
        store.subscriptions.clear();
        store.notify();
        await tester.pumpAndSettle();
        expect(store.subscriptions, isEmpty);

        final connectCta = find.text('连接 ChatGPT / Claude / RunningHub 自动读取');
        expect(connectCta, findsOneWidget);

        await tester.tap(connectCta);
        await tester.pumpAndSettle();
        expect(find.byType(PlatformPicker), findsOneWidget);

        // Pick ChatGPT -> MethodChoice -> `‹ 返回` -> PlatformPicker -> `取消` -> Home empty state.
        await tester.tap(find.text('ChatGPT'));
        await tester.pumpAndSettle();
        expect(find.byType(MethodChoice), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('editor_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(PlatformPicker), findsOneWidget);

        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
        expect(find.byType(PlatformPicker), findsNothing);
        expect(connectCta, findsOneWidget);
      },
    );

    testWidgets(
      '3. Immediate back from "登录并自动读取" with slow/hanging WebView close & account delete never freezes',
      (tester) async {
        final slowWebView = _SlowWebViewController();
        late _HangingDeleteAccountRepo hangingAccounts;

        await pumpApp(
          tester,
          size: const Size(393, 844),
          loginWebViewBuilder: (
            context,
            spec,
            onUrlChanged, {
            onViewCreated,
            onBlockedThirdPartyAuth,
            onLoginFormDetected,
            onCredentialSubmitted,
          }) => _SlowFakeWebView(controller: slowWebView),
          overrides: [
            accountRepositoryProvider.overrideWith((ref) {
              hangingAccounts = _HangingDeleteAccountRepo(
                ref.watch(inMemoryStoreProvider),
              );
              return hangingAccounts;
            }),
          ],
        );

        // Open add sheet -> ChatGPT -> MethodChoice -> 登录并自动读取.
        await tester.tap(find.byTooltip('添加订阅'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('ChatGPT').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('登录并自动读取'));
        await tester.pumpAndSettle();

        // ReadFlowPage opens at IntroStep; enter a label and proceed to LoginView.
        expect(find.byType(ReadFlowPage), findsOneWidget);
        await tester.enterText(find.byType(TextField), '测试慢通道号');
        await tester.pumpAndSettle();
        await tester.tap(find.text('继续登录'));
        await tester.pumpAndSettle();

        expect(find.byType(LoginView), findsOneWidget);
        expect(find.byKey(const ValueKey('slow_fake_webview')), findsOneWidget);

        // Verify V2.1 LoginView visual layout & hit-target hygiene:
        // - No persistent shield strip.
        // - Single-layer top bar with muted monochrome lock (NOT bright green).
        // - Back button hit target >= 48x44pt and strictly above WebView.
        expect(find.text('在此登录不会把密码发给 SubTrack'), findsNothing);
        expect(find.text('连接 ChatGPT'), findsOneWidget);
        final lockIcon = tester.widget<Icon>(
          find.byIcon(Icons.lock_outline_rounded),
        );
        final tokens = tester.element(find.byType(LoginView)).tokens;
        expect(lockIcon.color, equals(tokens.colors.textTertiary));
        expect(lockIcon.color, isNot(equals(tokens.colors.okFg)));

        final backBtn = find.byKey(const ValueKey('login_view_back_button'));
        final backRect = tester.getRect(backBtn);
        final webViewRect = tester.getRect(
          find.byKey(const ValueKey('slow_fake_webview')),
        );
        expect(backRect.width, greaterThanOrEqualTo(48));
        expect(backRect.height, greaterThanOrEqualTo(44));
        expect(backRect.bottom, lessThanOrEqualTo(webViewRect.top));

        // Tap `‹ 返回` on LoginView: MUST leave LoginView in the very next frame
        // even though `_SlowWebViewController.close()` never completes!
        await tester.tap(backBtn);
        await tester.pump();
        expect(find.byType(LoginView), findsNothing);
        expect(slowWebView.closeCalls, 1);

        // Now on IntroStep: tap `‹ 返回` -> MUST start popping ReadFlowPage
        // synchronously in the very next frame even though `accounts.delete()`
        // never completes, and settle cleanly right back on MethodChoice!
        final readFlowRoute = ModalRoute.of(
          tester.element(find.byType(ReadFlowPage)),
        )!;
        expect(readFlowRoute.isCurrent, isTrue);

        await tester.tap(find.byKey(const ValueKey('read_flow_back_button')));
        await tester.pump();
        expect(readFlowRoute.isCurrent, isFalse);

        await tester.pumpAndSettle();
        expect(find.byType(ReadFlowPage), findsNothing);
        expect(find.byType(MethodChoice), findsOneWidget);
        expect(hangingAccounts.deleteCalls, 1);
      },
    );

    testWidgets(
      '4. Immediate back from direct relogin LoginView & ReadingView with hanging channels',
      (tester) async {
        final slowWebView = _SlowWebViewController();

        await pumpWidgetInApp(
          tester,
          size: const Size(393, 844),
          readerBuilder: _HangingRefreshReaderService.new,
          loginWebViewBuilder: (
            context,
            spec,
            onUrlChanged, {
            onViewCreated,
            onBlockedThirdPartyAuth,
            onLoginFormDetected,
            onCredentialSubmitted,
          }) => _SlowFakeWebView(controller: slowWebView),
          child: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const ReadFlowPage(
                        platformId: 'claude',
                        accountId: 'acc-claude',
                        relogin: true,
                      ),
                    ),
                  ),
                  child: const Text('打开重登'),
                ),
              ),
            ),
          ),
        );

        // Case A: relogin=true skips intro -> LoginView directly -> tap `‹ 返回` pops synchronously.
        await tester.tap(find.text('打开重登'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginView), findsOneWidget);
        final reloginRoute = ModalRoute.of(
          tester.element(find.byType(LoginView)),
        )!;
        expect(reloginRoute.isCurrent, isTrue);

        await tester.tap(find.byKey(const ValueKey('login_view_back_button')));
        await tester.pump();
        expect(reloginRoute.isCurrent, isFalse);
        await tester.pumpAndSettle();
        expect(find.byType(LoginView), findsNothing);
        expect(find.text('打开重登'), findsOneWidget);
        expect(slowWebView.closeCalls, 1);

        // Case B: enter ReadingStep with hanging `reader.refresh()` -> tap `取消并返回` pops synchronously.
        await tester.tap(find.text('打开重登'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('login_view_finish_button')),
        );
        await tester.pump();
        expect(find.byType(ReadingView), findsOneWidget);
        expect(find.text('正在读取套餐与到期时间…'), findsOneWidget);
        final readingRoute = ModalRoute.of(
          tester.element(find.byType(ReadingView)),
        )!;
        expect(readingRoute.isCurrent, isTrue);

        await tester.tap(find.byKey(const ValueKey('reading_cancel_button')));
        await tester.pump();
        expect(readingRoute.isCurrent, isFalse);
        await tester.pumpAndSettle();
        expect(find.byType(ReadingView), findsNothing);
        expect(find.text('打开重登'), findsOneWidget);
      },
    );

    testWidgets('5. ReadConfirmView is frameless (zero AppCard)', (
      tester,
    ) async {
      await pumpWidgetInApp(
        tester,
        size: const Size(393, 844),
        child: Scaffold(
          body: ReadConfirmView(
            snapshot: const SubscriptionSnapshot(
              planName: 'Plus',
              priceMinor: 2000,
              currency: 'USD',
              noExpiry: true,
            ),
            previous: null,
            onSave: (_) {},
            onEditAfter: (_) {},
          ),
        ),
      );
      expect(find.byType(AppCard), findsNothing);
      expect(find.text('Plus'), findsOneWidget);
      expect(find.text(r'$20.00'), findsOneWidget);
      expect(find.text('不限时'), findsOneWidget);
    });
  });
}
