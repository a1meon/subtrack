import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:session_webview/session_webview.dart';

void main() {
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
