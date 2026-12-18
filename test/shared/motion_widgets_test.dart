import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/domain/value_objects/alert_level.dart';
import 'package:subtrack/shared/widgets/days_badge.dart';
import 'package:subtrack/shared/widgets/rolling_money_text.dart';
import 'package:subtrack/shared/widgets/spring_segmented_control.dart';
import 'package:subtrack/shared/widgets/staggered_entrance.dart';
import 'package:subtrack/shared/widgets/swipe_renew_container.dart';
import 'package:subtrack/shared/widgets/tactile_scale.dart';

Widget _harness(
  Widget child, {
  Brightness brightness = Brightness.dark,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: buildAppTheme(Brightness.light, platform: TargetPlatform.iOS),
    darkTheme: buildAppTheme(Brightness.dark, platform: TargetPlatform.iOS),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('SpringSegmentedControl & SlidingCategoryBar', () {
    testWidgets('hides zero counts and smoothly retargets across rapid taps', (
      tester,
    ) async {
      var selected = 'all';
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _harness(
            Padding(
              padding: const EdgeInsets.all(16),
              child: SlidingCategoryBar<String>(
                items: const [
                  SpringSegmentItem(value: 'all', label: '全部', count: 4),
                  SpringSegmentItem(value: 'ai', label: 'AI 工具', count: 3),
                  SpringSegmentItem(value: 'vpn', label: 'VPN 节点', count: 0),
                ],
                selected: selected,
                onChanged: (v) => setState(() => selected = v),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('4'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('0'), findsNothing, reason: 'zero counts are hidden');

      // Rapidly tap two targets mid-flight to verify velocity-preserving retargeting.
      await tester.tap(find.text('VPN 节点'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('AI 工具'));
      await tester.pumpAndSettle();

      expect(selected, 'ai');
      expect(tester.takeException(), isNull);
    });

    testWidgets('degrades cleanly under Reduced Motion', (tester) async {
      var selected = false;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _harness(
            disableAnimations: true,
            SpringSegmentedControl<bool>(
              dense: true,
              items: const [
                SpringSegmentItem(value: false, label: '月度'),
                SpringSegmentItem(value: true, label: '年度'),
              ],
              selected: selected,
              onChanged: (v) => setState(() => selected = v),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('年度'));
      await tester.pumpAndSettle();
      expect(selected, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('RollingMoneyText', () {
    testWidgets(
      'rolls digits vertically on increase and decrease, then settles',
      (tester) async {
        var amount = '240.00';
        var value = 24000.0;
        late StateSetter update;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return _harness(
                RollingMoneyText(
                  symbol: r'$',
                  symbolGap: true,
                  amountText: amount,
                  numericValue: value,
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(r'$ 240.00'), findsOneWidget);

        // Increase: 240.00 -> 2,880.00 should mount ClipRect odometer slots mid-flight.
        update(() {
          amount = '2,880.00';
          value = 288000.0;
        });
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          find.descendant(
            of: find.byType(RollingMoneyText),
            matching: find.byType(ClipRect),
          ),
          findsWidgets,
        );

        await tester.pumpAndSettle();
        expect(find.text(r'$ 2,880.00'), findsOneWidget);

        // Decrease: 2,880.00 -> 240.00 rolls downward and settles.
        update(() {
          amount = '240.00';
          value = 24000.0;
        });
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          find.descendant(
            of: find.byType(RollingMoneyText),
            matching: find.byType(ClipRect),
          ),
          findsWidgets,
        );

        await tester.pumpAndSettle();
        expect(find.text(r'$ 240.00'), findsOneWidget);
      },
    );

    testWidgets('skips vertical odometer roll under Reduced Motion', (
      tester,
    ) async {
      var amount = '240.00';
      var value = 24000.0;
      late StateSetter update;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return _harness(
              disableAnimations: true,
              RollingMoneyText(
                symbol: r'$',
                symbolGap: true,
                amountText: amount,
                numericValue: value,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      update(() {
        amount = '2,880.00';
        value = 288000.0;
      });
      await tester.pump(const Duration(milliseconds: 40));
      expect(
        find.descendant(
          of: find.byType(RollingMoneyText),
          matching: find.byType(ClipRect),
        ),
        findsNothing,
      );
      await tester.pumpAndSettle();
      expect(find.text(r'$ 2,880.00'), findsOneWidget);
    });
  });

  group('StaggeredEntrance', () {
    testWidgets(
      'plays once per generationId and replays when generationId increments',
      (tester) async {
        final registry = StaggeredRegistry();
        var generation = 0;
        late StateSetter update;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return _harness(
                StaggeredEntrance(
                  index: 2,
                  generationId: generation,
                  itemKey: 'row-a',
                  registry: registry,
                  child: const Text('Item A'),
                ),
              );
            },
          ),
        );

        final opacityFinder = find.descendant(
          of: find.byType(StaggeredEntrance),
          matching: find.byType(Opacity),
        );
        // Early in generation 0: opacity is still ramping up from 0.
        await tester.pump(const Duration(milliseconds: 40));
        final earlyOpacity = tester.widget<Opacity>(opacityFinder);
        expect(earlyOpacity.opacity, lessThan(1.0));

        await tester.pumpAndSettle();
        expect(opacityFinder, findsNothing);

        // Rebuilding with same generationId does NOT replay.
        update(() {});
        await tester.pump(const Duration(milliseconds: 20));
        expect(opacityFinder, findsNothing);

        // Incrementing generationId replays cleanly.
        update(() => generation = 1);
        await tester.pump(const Duration(milliseconds: 40));
        expect(opacityFinder, findsOneWidget);
        await tester.pumpAndSettle();
        expect(opacityFinder, findsNothing);
      },
    );

    testWidgets('uses zero translateY under Reduced Motion', (tester) async {
      await tester.pumpWidget(
        _harness(
          disableAnimations: true,
          const StaggeredEntrance(
            index: 3,
            generationId: 0,
            child: Text('Reduced Item'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 40));
      expect(
        find.descendant(
          of: find.byType(StaggeredEntrance),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
      await tester.pumpAndSettle();
      expect(find.text('Reduced Item'), findsOneWidget);
    });
  });

  group('TactileScale', () {
    testWidgets('scales down to 0.98 on press and rebounds to 1.0 on release', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          const TactileScale(
            child: SizedBox(width: 120, height: 48, child: Text('Press Me')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final center = tester.getCenter(find.text('Press Me'));
      final gesture = await tester.startGesture(center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final pressedTransform = tester.widget<Transform>(
        find.descendant(
          of: find.byType(TactileScale),
          matching: find.byType(Transform),
        ),
      );
      expect(pressedTransform.transform.storage[0], closeTo(0.98, 0.01));

      await gesture.up();
      await tester.pumpAndSettle();

      final releasedTransform = tester.widget<Transform>(
        find.descendant(
          of: find.byType(TactileScale),
          matching: find.byType(Transform),
        ),
      );
      expect(releasedTransform.transform.storage[0], closeTo(1.0, 0.005));
    });

    testWidgets('does not scale under Reduced Motion', (tester) async {
      await tester.pumpWidget(
        _harness(
          disableAnimations: true,
          const TactileScale(
            child: SizedBox(width: 120, height: 48, child: Text('Press Me')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Press Me')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final transform = tester.widget<Transform>(
        find.descendant(
          of: find.byType(TactileScale),
          matching: find.byType(Transform),
        ),
      );
      expect(transform.transform.storage[0], 1.0);
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });

  group('DaysBadge & SwipeRenewContainer', () {
    testWidgets(
      'DaysBadge renders quiet text for >3d and 6px dot + semantics for <=3d',
      (tester) async {
        await tester.pumpWidget(
          _harness(
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DaysBadge(level: AlertLevel.ok, label: '14 天后', daysLeft: 14),
                DaysBadge(level: AlertLevel.danger, label: '明天', daysLeft: 1),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('14 天后'), findsOneWidget);
        expect(find.text('明天'), findsOneWidget);
        final handle = tester.ensureSemantics();
        expect(find.bySemanticsLabel('即将到期，明天'), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets(
      'SwipeRenewContainer invokes onRenew only past 70px threshold',
      (tester) async {
        var renewCount = 0;
        await tester.pumpWidget(
          _harness(
            SizedBox(
              width: 360,
              height: 68,
              child: SwipeRenewContainer(
                onRenew: () => renewCount++,
                child: const ColoredBox(
                  color: Color(0xFF111114),
                  child: Center(child: Text('Row Body')),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.drag(find.text('Row Body'), const Offset(-45, 0));
        await tester.pumpAndSettle();
        expect(renewCount, 0);

        await tester.drag(find.text('Row Body'), const Offset(-100, 0));
        await tester.pumpAndSettle();
        expect(renewCount, 1);
      },
    );
  });
}
