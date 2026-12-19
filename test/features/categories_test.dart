import 'dart:io' show File;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/local/platform_catalog_loader.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/subscription_category.dart';
import 'package:subtrack/features/home/home_category_filter.dart';
import 'package:subtrack/features/home/view/home_sidebar.dart';
import 'package:subtrack/features/subscriptions/view/open_subscription_editor.dart';
import 'package:subtrack/features/subscriptions/view/platform_picker.dart';
import 'package:subtrack/shared/platform_categories.dart';
import 'package:subtrack/shared/widgets/spring_segmented_control.dart';

import '../helpers/pump_app.dart';

Future<void> choose(WidgetTester tester, Finder item) async {
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

void main() {
  final catalog = PlatformCatalogLoader.parseJsonString(
    File('assets/platforms.json').readAsStringSync(),
  ).map((e) => e.toPlatform()).toList();

  test('category aliases retain all ten AI results without double counting or matching unrelated brands', () {
    List<String> ids(String q) => catalog
        .where((p) => matchesPlatformQuery(p, q))
        .map((p) => p.id)
        .toList();
    expect(ids('Ai'), hasLength(10));
    expect(ids('AI 工具'), ids('ai'));
    expect(ids(' AI 编程 '), ['cursor', 'github_copilot']);
    expect(ids('绘画'), unorderedEquals(['midjourney', 'runninghub']));
    expect(ids('网盘'), unorderedEquals(['icloud_plus', 'baidu_netdisk']));
    expect(ids('gemini'), ['gemini']);
    expect(ids('Office 365'), ['microsoft_365']);
    expect(ids('京东plus'), ['jd_plus']);
    expect(ids('隐私'), ['1password']);
    expect(
      UiCategoryFilter.values.skip(1).map((c) => c.category),
      PlatformCategory.values,
    );
  });

  for (final desktop in [false, true]) {
    testWidgets(
      'all categories and cross-category search through overflow on ${desktop ? 'Mac' : '320pt phone'}',
      (tester) async {
        final container = await pumpApp(
          tester,
          seed: false,
          size: desktop ? const Size(1280, 800) : const Size(320, 568),
          platform: desktop ? TargetPlatform.macOS : TargetPlatform.iOS,
        );
        final store = container.read(inMemoryStoreProvider);
        store.platforms.addAll(catalog);
        await container
            .read(platformRepositoryProvider)
            .addCustom(name: 'Cursor Plus', iconEmoji: '🎯');
        await tester.pumpAndSettle();
        await tester.tap(
          desktop
              ? find.text('添加')
              : find.byKey(const ValueKey('bottom_nav_add_button')),
        );
        await tester.pumpAndSettle();
        final picker = find.byType(PlatformPicker);
        final bar = find.descendant(
          of: picker,
          matching: find.byType(SlidingCategoryBar<UiCategoryFilter>),
        );
        SlidingCategoryBar<UiCategoryFilter> rail() => tester.widget(bar);
        expect(rail().items.map((item) => item.count), [
          37,
          6,
          8,
          4,
          5,
          2,
          2,
          2,
          3,
          3,
          1,
          1,
        ]);
        expect(find.text('自定义平台'), findsOneWidget);
        Future<void> select(UiCategoryFilter category) async {
          await tester.tap(
            find.descendant(of: picker, matching: find.byTooltip('更多分类')),
          );
          await tester.pumpAndSettle();
          await choose(
            tester,
            find.widgetWithText(
              PopupMenuItem<UiCategoryFilter>,
              category.label,
            ),
          );
          expect(rail().selected, category);
          final label = find.descendant(
            of: bar,
            matching: find.text(category.label),
          );
          expect(label.hitTestable(), findsOneWidget);
        }

        await select(UiCategoryFilter.security);
        expect(find.text('1Password'), findsOneWidget);
        expect(find.text('Cursor'), findsNothing);
        await select(UiCategoryFilter.other);
        expect(find.text('Cursor Plus'), findsOneWidget);
        final search = find.widgetWithText(TextField, '搜索平台');
        await tester.enterText(search, 'AI');
        await tester.pumpAndSettle();
        expect(rail().selected, UiCategoryFilter.all);
        expect(rail().items.first.count, 10);
        expect(find.text('Cursor'), findsOneWidget);
        expect(find.text('Midjourney'), findsOneWidget);
        await select(UiCategoryFilter.design);
        expect(find.text('Cursor'), findsNothing);
        expect(find.text('RunningHub'), findsOneWidget);
        await tester.enterText(search, 'cursor');
        await tester.pumpAndSettle();
        expect(find.text('Cursor Plus'), findsOneWidget);
        expect(find.text('Cursor'), findsOneWidget);
        await select(UiCategoryFilter.development);
        expect(find.text('Cursor Plus'), findsNothing);
        await select(UiCategoryFilter.all);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'custom creation never reuses names and subscription choice stays independent',
    (tester) async {
      final container = await pumpApp(tester);
      final store = container.read(inMemoryStoreProvider);
      await tester.tap(find.byKey(const ValueKey('bottom_nav_add_button')));
      await tester.pumpAndSettle();
      await choose(
        tester,
        find.byKey(const ValueKey('add_custom_platform_entry')),
      );
      final name = find.widgetWithText(TextField, '如 自建机场 / 服务名');
      await tester.enterText(name, 'chatGPT');
      await choose(
        tester,
        find.byKey(const ValueKey('custom_platform_category_picker')),
      );
      await choose(
        tester,
        find.widgetWithText(PopupMenuItem<PlatformCategory>, '办公效率'),
      );
      final submit = find.byKey(
        const ValueKey('custom_platform_submit_button'),
      );
      await choose(tester, submit);
      expect(find.text('已有同名平台，请换一个名称'), findsOneWidget);
      expect(store.platforms.where((p) => p.isCustom), isEmpty);

      await tester.enterText(name, 'ChatGPT Plus');
      await choose(tester, submit);
      final custom = store.platforms.singleWhere((p) => p.isCustom);
      expect(custom.category, PlatformCategory.productivity);
      await tester.enterText(find.widgetWithText(TextField, '必填'), '18');
      await choose(
        tester,
        find.byKey(const ValueKey('form_more_options_toggle')),
      );
      await choose(
        tester,
        find.byKey(const ValueKey('subscription_category_picker')),
      );
      await choose(
        tester,
        find.widgetWithText(PopupMenuItem<PlatformCategory>, '开发工具'),
      );
      await tester.tap(find.byKey(const ValueKey('editor_mobile_save_button')));
      await tester.pumpAndSettle();
      expect(store.accounts.last.platformId, custom.id);
      expect(
        SubscriptionCategory.read(store.subscriptions.last.manualFields),
        PlatformCategory.development,
      );
      expect(store.platforms.last.category, PlatformCategory.productivity);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'manual category-only save preserves an unpriced row and filters home independently',
    (tester) async {
      final container = await pumpApp(tester);
      final store = container.read(inMemoryStoreProvider);
      final original = store.subscriptions.first.copyWith(
        priceMinor: null,
        currency: null,
        reminderOffsets: [5, 2],
        note: '保留备注',
        manualFields: {'planName'},
      );
      store.subscriptions[0] = original;
      store.notify();
      await tester.pumpAndSettle();
      final context = tester.element(
        find.byKey(const ValueKey('bottom_nav_add_button')),
      );
      final result = openSubscriptionEditor(
        context,
        subscriptionId: original.id,
      );
      await tester.pumpAndSettle();
      await choose(
        tester,
        find.byKey(const ValueKey('subscription_category_picker')),
      );
      await choose(
        tester,
        find.widgetWithText(PopupMenuItem<PlatformCategory>, '购物与会员'),
      );
      expect(store.subscriptions.first, original);
      await tester.tap(find.byKey(const ValueKey('editor_mobile_save_button')));
      await tester.pumpAndSettle();
      await result;
      final updated = store.subscriptions.first;
      expect(
        updated,
        original.copyWith(
          manualFields: {'planName', 'category:membership'},
          localUpdatedAt: updated.localUpdatedAt,
        ),
      );
      expect(
        SubscriptionCategory.read(store.subscriptions[1].manualFields),
        isNull,
      );
      await tester.tap(find.byTooltip('更多分类'));
      await tester.pumpAndSettle();
      await choose(
        tester,
        find.widgetWithText(PopupMenuItem<UiCategoryFilter>, '购物与会员'),
      );
      expect(find.text('本月预计支出 · 购物与会员'), findsOneWidget);
      expect(find.textContaining('· 工作号'), findsWidgets);
      expect(find.textContaining('· 个人号'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Mac sidebar and summary follow subscription choices, search resets category',
    (tester) async {
      final container = await pumpApp(
        tester,
        platform: TargetPlatform.macOS,
        size: const Size(1280, 800),
      );
      await container
          .read(subscriptionRepositoryProvider)
          .setCategory('sub-1', PlatformCategory.security);
      await tester.pumpAndSettle();
      final item = find.widgetWithText(SidebarItem, '安全隐私');
      await choose(tester, item);
      expect(tester.widget<SidebarItem>(item).count, 1);
      expect(find.text('本月预计支出 · 安全隐私'), findsOneWidget);
      expect(find.textContaining('1 项有效'), findsOneWidget);
      expect(
        find
            .descendant(
              of: find.byType(SlidingCategoryBar<UiCategoryFilter>),
              matching: find.text('安全隐私'),
            )
            .hitTestable(),
        findsOneWidget,
      );
      await tester.enterText(find.widgetWithText(TextField, '搜索 ⌘F'), '设计');
      await tester.pumpAndSettle();
      expect(container.read(homeCategoryProvider), UiCategoryFilter.all);
      expect(find.textContaining('· 主账号'), findsWidgets);
      expect(find.textContaining('· 工作号'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
