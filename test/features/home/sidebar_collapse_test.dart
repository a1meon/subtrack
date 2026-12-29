import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/features/home/home_controller.dart';
import 'package:subtrack/features/home/view/home_search_field.dart';
import 'package:subtrack/features/home/view/home_sidebar.dart';

import '../../helpers/pump_app.dart';

void main() {
  List<(String, double)> entries(WidgetTester tester) => [
    for (final e in find.byType(SidebarItem).evaluate())
      if ((e.widget as SidebarItem).label != '搜索')
        (
          (e.widget as SidebarItem).label,
          tester.getTopLeft(find.byWidget(e.widget)).dy,
        ),
  ];

  testWidgets('collapsing keeps every entry in order and at the same height', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(1180, 760),
      platform: TargetPlatform.macOS,
    );
    final open = entries(tester);
    final openWidth = tester.getSize(find.byType(HomeSidebar)).width;
    expect(open.last.$1, '设置');

    await tester.tap(find.byTooltip('收起侧栏（⌃⌘S）'));
    // No overflow at any width on the way.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(HomeSidebar)).width, lessThan(openWidth));
    expect(entries(tester), open);
    expect(find.byTooltip('设置'), findsOneWidget);

    await tester.tap(find.byTooltip('展开侧栏（⌃⌘S）'));
    await tester.pumpAndSettle();
    expect(entries(tester), open);
  });

  testWidgets('a query stays visible when the window narrows', (tester) async {
    final c = await pumpApp(
      tester,
      size: const Size(1180, 760),
      platform: TargetPlatform.macOS,
    );
    await tester.enterText(find.byType(TextField), 'ChatGPT');
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(800, 760);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(HomeSearchField, 'ChatGPT'), findsOneWidget);
    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pumpAndSettle();
    expect(c.read(homeSearchProvider), '');
  });

  testWidgets('⌘F opens a search field on the icon rail', (tester) async {
    await pumpApp(
      tester,
      size: const Size(800, 760),
      platform: TargetPlatform.macOS,
    );
    expect(find.byType(HomeSearchField), findsNothing);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
      isTrue,
    );
  });

  testWidgets('phone has a search that filters the list', (tester) async {
    final c = await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('home_search_button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '没有这个平台');
    await tester.pumpAndSettle();
    expect(c.read(homeSearchProvider), '没有这个平台');
    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pumpAndSettle();
    expect(c.read(homeSearchProvider), '');
  });

  test('refresh message names expired logins', () {
    expect(refreshMessage((updated: 0, needsLogin: 2), null), '2 个账号需要重新登录');
    expect(
      refreshMessage((updated: 1, needsLogin: 1), null),
      '已更新 1 个账号，1 个账号需要重新登录',
    );
    expect(refreshMessage((updated: 0, needsLogin: 0), null), '已刷新');
  });
}
