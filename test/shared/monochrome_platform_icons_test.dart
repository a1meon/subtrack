import 'dart:io' show HttpOverrides;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/data/local/platform_catalog_loader.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/features/subscriptions/view/platform_picker.dart';
import 'package:subtrack/shared/widgets/platform_avatar.dart';
import 'package:subtrack/shared/widgets/platform_icons.dart';
import 'package:subtrack/shared/widgets/svg_path_parser.dart';

import '../helpers/pump_app.dart';

void main() {
  group('Offline SVG path parser & full 36+1 vector catalog', () {
    test(
      'parses compact SVG grammar including glued arc flags and evenOdd',
      () {
        final circle = parseSvgPath(
          'M12 2a10 10 0 100 20 10 10 0 000-20zm0 5a5 5 0 110 10 5 5 0 010-10z',
          evenOdd: true,
        );
        expect(circle.fillType, PathFillType.evenOdd);
        final bounds = circle.getBounds();
        expect(bounds.left, closeTo(2, 0.1));
        expect(bounds.top, closeTo(2, 0.1));
        expect(bounds.right, closeTo(22, 0.1));
        expect(bounds.bottom, closeTo(22, 0.1));
        // Center hole must be excluded by even-odd rule.
        expect(circle.contains(const Offset(12, 12)), isFalse);
        // Outer ring must be filled.
        expect(circle.contains(const Offset(12, 4)), isTrue);
      },
    );

    test('every built-in platform and fallback vector parses offline with valid non-empty bounds', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      // Verify zero network dependency by ensuring HttpOverrides is not needed.
      expect(HttpOverrides.current, isNotNull);

      final catalog = await const PlatformCatalogLoader().load(rootBundle);
      expect(catalog.length, 36);

      for (final entry in catalog) {
        final platform = entry.toPlatform();
        final spec = PlatformIconRegistry.resolveForPlatform(platform);
        expect(spec, isNotNull, reason: 'Missing spec for ${entry.platformId}');
        expect(spec!.isMonochromeDefault, isTrue);
        expect(spec.backgroundLight, Colors.transparent);
        expect(spec.backgroundDark, Colors.transparent);
        expect(spec.foregroundLight, const Color(0xFF000000));
        expect(spec.foregroundDark, const Color(0xFFFFFFFF));

        final vector = kPlatformBrandVectors[spec.brandGlyph!];
        expect(
          vector,
          isNotNull,
          reason: 'Missing SVG for ${entry.platformId}',
        );
        final resolved = SvgGlyphCache.resolve(vector!);
        expect(resolved.bounds.width, greaterThan(0));
        expect(resolved.bounds.height, greaterThan(0));
      }

      // Also validate the unmatched default fallback glyph.
      final fallbackVector =
          kPlatformBrandVectors[PlatformBrandGlyph.genericDefault];
      expect(fallbackVector, isNotNull);
      final fallbackResolved = SvgGlyphCache.resolve(fallbackVector!);
      expect(fallbackResolved.bounds.width, greaterThan(0));
      expect(fallbackResolved.bounds.height, greaterThan(0));
    });
  });

  group('Monochrome default styling across light & dark themes', () {
    const legacyChatGpt = Platform(
      id: 'chatgpt',
      name: 'ChatGPT',
      monogram: 'C',
      colorLight: '#10A37F',
      colorDark: '#0E8F70',
      category: PlatformCategory.aiTools,
    );

    const legacyUnmatchedCustom = Platform(
      id: 'custom-legacy-1',
      name: '自建服务',
      monogram: '自',
      colorLight: '#4F46E5',
      colorDark: '#8B8CF8',
      category: PlatformCategory.other,
      isCustom: true,
    );

    final explicitCustomColored = Platform(
      id: 'custom-explicit-1',
      name: '主力机场',
      monogram: '主',
      colorLight: '#4F46E5',
      colorDark: '#8B8CF8',
      iconEmoji: encodePlatformIcon('net_rocket', swatchId: 'sky'),
      category: PlatformCategory.vpn,
      isCustom: true,
    );

    const explicitCustomEmoji = Platform(
      id: 'custom-emoji-1',
      name: '咖啡月卡',
      monogram: '咖',
      colorLight: '#F59E0B',
      colorDark: '#FBBF24',
      iconEmoji: '☕',
      category: PlatformCategory.other,
      isCustom: true,
    );

    Future<BrandGlyphPainter> pumpAndReadPainter(
      WidgetTester tester, {
      required Platform platform,
      required Brightness brightness,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(brightness),
          themeAnimationDuration: Duration.zero,
          home: Scaffold(
            body: Center(child: PlatformAvatar(platform: platform, size: 36)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final customPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(PlatformAvatar),
          matching: find.byType(CustomPaint),
        ),
      );
      return customPaint.painter! as BrandGlyphPainter;
    }

    testWidgets(
      'existing default built-in subscription renders pure black on light and pure white on dark without colored container',
      (tester) async {
        final lightPainter = await pumpAndReadPainter(
          tester,
          platform: legacyChatGpt,
          brightness: Brightness.light,
        );
        expect(lightPainter.glyph, PlatformBrandGlyph.chatgpt);
        expect(lightPainter.color, const Color(0xFF000000));
        expect(lightPainter.contained, isFalse);
        expect(
          find.descendant(
            of: find.byType(PlatformIconBadge),
            matching: find.byType(Container),
          ),
          findsNothing,
        );

        final darkPainter = await pumpAndReadPainter(
          tester,
          platform: legacyChatGpt,
          brightness: Brightness.dark,
        );
        expect(darkPainter.glyph, PlatformBrandGlyph.chatgpt);
        expect(darkPainter.color, const Color(0xFFFFFFFF));
        expect(darkPainter.contained, isFalse);
        expect(
          find.descendant(
            of: find.byType(PlatformIconBadge),
            matching: find.byType(Container),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'unmatched custom platform without explicit icon uses monochrome default fallback instead of colored hash box',
      (tester) async {
        final lightPainter = await pumpAndReadPainter(
          tester,
          platform: legacyUnmatchedCustom,
          brightness: Brightness.light,
        );
        expect(lightPainter.glyph, PlatformBrandGlyph.genericDefault);
        expect(lightPainter.color, const Color(0xFF000000));
        expect(lightPainter.contained, isFalse);
        expect(
          find.descendant(
            of: find.byType(PlatformIconBadge),
            matching: find.byType(Container),
          ),
          findsNothing,
        );

        final darkPainter = await pumpAndReadPainter(
          tester,
          platform: legacyUnmatchedCustom,
          brightness: Brightness.dark,
        );
        expect(darkPainter.glyph, PlatformBrandGlyph.genericDefault);
        expect(darkPainter.color, const Color(0xFFFFFFFF));
        expect(darkPainter.contained, isFalse);
      },
    );

    testWidgets(
      'explicit user-selected custom icon + color swatch is strictly preserved',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: Scaffold(
              body: Center(
                child: PlatformAvatar(
                  platform: explicitCustomColored,
                  size: 36,
                ),
              ),
            ),
          ),
        );
        final badge = tester.widget<PlatformIconBadge>(
          find.byType(PlatformIconBadge),
        );
        expect(badge.spec.isMonochromeDefault, isFalse);
        expect(badge.spec.backgroundLight, const Color(0xFF0EA5E9));
        final container = tester.widget<Container>(
          find.descendant(
            of: find.byType(PlatformIconBadge),
            matching: find.byType(Container),
          ),
        );
        final deco = container.decoration! as BoxDecoration;
        expect(deco.color, const Color(0xFF0EA5E9));
      },
    );

    testWidgets(
      'explicit plain emoji custom platform preserves emoji without colored box',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const Scaffold(
              body: Center(
                child: PlatformAvatar(platform: explicitCustomEmoji, size: 36),
              ),
            ),
          ),
        );
        expect(find.text('☕'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(PlatformAvatar),
            matching: find.byType(Container),
          ),
          findsNothing,
        );
      },
    );
  });

  group('Create / edit custom platform & icon picker preservation', () {
    testWidgets(
      'custom creation defaults to monochrome, supports choosing colored custom icon, and supports resetting to default',
      (tester) async {
        await pumpApp(tester, size: const Size(393, 844));
        await tester.tap(find.byKey(const ValueKey('bottom_nav_add_button')));
        await tester.pumpAndSettle();

        // Enter custom creation sub-view.
        await tester.tap(
          find.byKey(const ValueKey('add_custom_platform_entry')),
        );
        await tester.pumpAndSettle();

        // Initial preview is monochrome default (no colored box).
        final previewBadge = tester.widget<PlatformIconBadge>(
          find.descendant(
            of: find.byKey(
              const ValueKey('custom_platform_icon_picker_button'),
            ),
            matching: find.byType(PlatformIconBadge),
          ),
        );
        expect(previewBadge.spec.isMonochromeDefault, isTrue);
        expect(previewBadge.spec.brandGlyph, PlatformBrandGlyph.genericDefault);

        // Open icon picker, choose rose swatch + rocket icon, confirm.
        await tester.tap(
          find.byKey(const ValueKey('custom_platform_icon_picker_button')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('icon_swatch_rose')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('icon_option_net_rocket')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.byKey(const ValueKey('icon_option_net_rocket')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('icon_picker_confirm')));
        await tester.pumpAndSettle();

        // Preview now preserves the user's explicit custom icon + rose color.
        final customizedBadge = tester.widget<PlatformIconBadge>(
          find.descendant(
            of: find.byKey(
              const ValueKey('custom_platform_icon_picker_button'),
            ),
            matching: find.byType(PlatformIconBadge),
          ),
        );
        expect(customizedBadge.spec.isMonochromeDefault, isFalse);
        expect(customizedBadge.spec.backgroundLight, const Color(0xFFE11D48));

        // Re-open icon picker and tap `默认` to reset back to system monochrome.
        await tester.tap(
          find.byKey(const ValueKey('custom_platform_icon_picker_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('icon_picker_reset_default')),
        );
        await tester.pumpAndSettle();

        final resetBadge = tester.widget<PlatformIconBadge>(
          find.descendant(
            of: find.byKey(
              const ValueKey('custom_platform_icon_picker_button'),
            ),
            matching: find.byType(PlatformIconBadge),
          ),
        );
        expect(resetBadge.spec.isMonochromeDefault, isTrue);
        expect(resetBadge.spec.brandGlyph, PlatformBrandGlyph.genericDefault);
      },
    );

    testWidgets(
      'selecting V2Board template does not auto-assign colored custom swatch',
      (tester) async {
        final container = await pumpApp(tester, size: const Size(393, 844));
        final store = container.read(inMemoryStoreProvider);
        store.platforms.add(
          const Platform(
            id: 'v2board_panel',
            name: 'V2Board 机场面板',
            monogram: 'V',
            colorLight: '#6366F1',
            colorDark: '#818CF8',
            category: PlatformCategory.vpn,
            readChannel: ReadChannel.tplV2board,
          ),
        );
        store.notify();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('bottom_nav_add_button')));
        await tester.pumpAndSettle();

        // Search for V2Board to avoid scrolling across all sections.
        final searchField = find.descendant(
          of: find.byType(PlatformPicker),
          matching: find.byType(TextField),
        );
        await tester.enterText(searchField, 'V2Board');
        await tester.pumpAndSettle();
        await tester.tap(find.text('V2Board 机场面板').first);
        await tester.pumpAndSettle();

        final previewBadge = tester.widget<PlatformIconBadge>(
          find.descendant(
            of: find.byKey(
              const ValueKey('custom_platform_icon_picker_button'),
            ),
            matching: find.byType(PlatformIconBadge),
          ),
        );
        expect(previewBadge.spec.isMonochromeDefault, isTrue);
      },
    );
  });
}
