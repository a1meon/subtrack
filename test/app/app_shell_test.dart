import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/theme/app_theme.dart';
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
}
