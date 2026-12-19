import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:session_webview/session_webview.dart';
import 'package:session_webview/src/messages.g.dart';
import 'package:session_webview/src/session_webview_events.dart';

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
    testWidgets(
      'listener precedes native start and stops on dispose $platform',
      (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final order = <String>[];
        const channel = BasicMessageChannel<Object?>(
          'dev.flutter.pigeon.session_webview.SessionWebViewHostApi.startLogin',
          SessionWebViewHostApi.pigeonChannelCodec,
        );
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockDecodedMessageHandler(channel, (message) async {
          final id = (message! as List<Object?>).single! as int;
          order.add('start');
          SessionWebViewEvents.instance.onNavigationStatus(id, 'blocked');
          return <Object?>[null];
        });
        addTearDown(
          () => messenger.setMockDecodedMessageHandler(channel, null),
        );
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: SessionWebView(
              sessionKey: '00000000-0000-4000-8000-000000000001',
              initialUrl: Uri.https('offline.invalid', '/'),
              allowedHosts: const ['offline.invalid'],
              onViewCreated: (_) => order.add('created'),
              onNavigationStatus: order.add,
            ),
          ),
        );
        final created = platform == TargetPlatform.iOS
            ? tester
                  .widget<UiKitView>(find.byType(UiKitView))
                  .onPlatformViewCreated
            : tester
                  .widget<AppKitView>(find.byType(AppKitView))
                  .onPlatformViewCreated;
        created!(81);
        await tester.pump();
        expect(order, ['created', 'start', 'blocked']);
        await tester.pumpWidget(const SizedBox());
        SessionWebViewEvents.instance.onNavigationStatus(81, 'timeout');
        expect(order, hasLength(3));
      },
    );
  }

  testWidgets('SessionWebView configures EagerGestureRecognizer on iOS', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SessionWebView(
          sessionKey: '00000000-0000-4000-8000-000000000001',
          initialUrl: Uri.parse('https://chatgpt.com/'),
          allowedHosts: const ['chatgpt.com'],
        ),
      ),
    );

    final view = tester.widget<UiKitView>(find.byType(UiKitView));
    expect(view.gestureRecognizers, isNotNull);
    expect(view.gestureRecognizers, isNotEmpty);
    final recognizer = view.gestureRecognizers!.first.constructor();
    expect(recognizer, isA<EagerGestureRecognizer>());
    recognizer.dispose();
  });

  testWidgets('SessionWebView configures EagerGestureRecognizer on macOS', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SessionWebView(
          sessionKey: '00000000-0000-4000-8000-000000000001',
          initialUrl: Uri.parse('https://chatgpt.com/'),
          allowedHosts: const ['chatgpt.com'],
        ),
      ),
    );

    final view = tester.widget<AppKitView>(find.byType(AppKitView));
    expect(view.gestureRecognizers, isNotNull);
    expect(view.gestureRecognizers, isNotEmpty);
    final recognizer = view.gestureRecognizers!.first.constructor();
    expect(recognizer, isA<EagerGestureRecognizer>());
    recognizer.dispose();
  });
}
