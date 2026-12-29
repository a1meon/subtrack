import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/app.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/router.dart';
import 'package:subtrack/data/remote/auth_callback_link.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_sync_service.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';

import '../helpers/pump_app.dart';

/// Sign in links from the email arrive from the browser, whatever page the
/// app is showing. The outcome must always be visible.
void main() {
  late InMemorySyncService sync;

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final clock = FixedClock(testNow);
    sync = InMemorySyncService(clock: clock, latency: Duration.zero);
    addTearDown(sync.dispose);
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        useFakeDataProvider.overrideWithValue(true),
        syncServiceProvider.overrideWithValue(sync),
      ],
    );
    addTearDown(container.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: SubTrackApp(router: createAppRouter()),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> link(WidgetTester t, String suffix) async {
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      'app.subtrack/deep_link',
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('onLink', '$subtrackAuthRedirectUrl$suffix'),
      ),
      (_) {},
    );
    await t.pumpAndSettle();
  }

  const expired =
      '#error=access_denied&error_code=otp_expired'
      '&error_description=Email+link+is+invalid+or+has+expired';

  // One test: the bridge registers its native handler once per process.
  testWidgets('sign-in links always show their outcome', (t) async {
    await open(t);
    await link(t, expired);
    expect(sync.currentState.email, isNull);
    expect(find.textContaining('这个登录链接已失效'), findsOneWidget);
    expect(find.text('发送登录邮件'), findsOneWidget);

    await link(t, '?code=0a1b2c3d-0a1b-2c3d-4e5f-0a1b2c3d4e5f');
    expect(sync.currentState.email, isNotNull);
    expect(find.text('云同步'), findsWidgets);
    expect(find.text(sync.currentState.email!), findsOneWidget);
    // A second click must not turn the page into an error.
    await link(t, expired);
    expect(find.textContaining('这个登录链接已失效'), findsNothing);
  });
}
