import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/app.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/router.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_store.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/features/accounts/view/platform_detail_page.dart';
import 'package:subtrack/features/home/home_controller.dart';
import 'package:subtrack/features/home/view/home_page.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('date picker is in Chinese', (tester) async {
    await pumpApp(tester, location: '/subscriptions/sub-3/edit');
    await tester.tap(find.textContaining('2026年12月22日').first);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    // Month header and weekday initials come from the zh localizations.
    expect(find.textContaining('2026年12月'), findsWidgets);
    expect(find.text('一'), findsWidgets);
    expect(find.text('December 2026'), findsNothing);
  });

  testWidgets('iOS: swipe from the left edge goes back', (tester) async {
    await pumpApp(tester, location: '/');
    await tester.tap(find.textContaining('· 个人').last);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsNothing);
    final gesture = await tester.startGesture(const Offset(5, 400));
    await gesture.moveBy(const Offset(300, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  test('iOS uses the Cupertino transition (no FadeForwards override)', () {
    final theme = buildAppTheme(Brightness.light, platform: TargetPlatform.iOS);
    expect(
      theme.pageTransitionsTheme.builders[TargetPlatform.iOS],
      isNull,
      reason: 'falls back to CupertinoPageTransitionsBuilder (swipe back)',
    );
  });

  testWidgets(
    'SubTrackApp sets title SubTrack and routes reminder openRequests',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final clock = FixedClock(testNow);
      final openRequests = StreamController<List<String>>.broadcast();
      addTearDown(openRequests.close);
      final router = createAppRouter(initialLocation: '/settings');
      addTearDown(router.dispose);

      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          useFakeDataProvider.overrideWithValue(true),
          inMemoryStoreProvider.overrideWith((ref) {
            final store = InMemoryStore(clock: clock);
            ref.onDispose(store.dispose);
            return store;
          }),
          reminderOpenRequestsProvider.overrideWith(
            (ref) => openRequests.stream,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: SubTrackApp(router: router, platform: TargetPlatform.iOS),
        ),
      );
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.title, 'SubTrack');

      // Single subscription notification opens its platform detail with back nav.
      openRequests.add(['sub-3']);
      await tester.pumpAndSettle();
      expect(find.byType(PlatformDetailPage), findsOneWidget);
      expect(find.text('Claude'), findsOneWidget);
      expect(container.read(selectedSubscriptionProvider), 'sub-3');

      // Merged notification (multiple ids) navigates to home.
      openRequests.add(['sub-1', 'sub-3']);
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);

      // Unknown / deleted subscription falls back to home.
      router.go('/settings');
      await tester.pumpAndSettle();
      openRequests.add(['deleted-sub']);
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
    },
  );
}
