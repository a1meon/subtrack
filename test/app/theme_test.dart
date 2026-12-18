import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/theme/app_colors.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/app/theme/app_tokens.dart';
import 'package:subtrack/app/theme/design_tokens.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('Obsidian dark and Porcelain light themes carry V2 tokens', () {
    final light = buildAppTheme(
      Brightness.light,
      platform: TargetPlatform.iOS,
    ).extension<AppTokens>()!;
    final dark = buildAppTheme(
      Brightness.dark,
      platform: TargetPlatform.iOS,
    ).extension<AppTokens>()!;

    expect(dark.colors.bgCanvas, const Color(0xFF09090B));
    expect(dark.colors.bgSurface, const Color(0xFF111114));
    expect(dark.colors.accent, const Color(0xFFFAFAFA));
    expect(dark.colors.textOnAccent, const Color(0xFF09090B));
    expect(dark.colors.dangerDot, const Color(0xFFFF6166));
    expect(
      dark.elevation.card,
      isEmpty,
      reason: 'Obsidian dark cards rely on 1px hairline + specular rim, not drop shadows',
    );

    expect(light.colors.bgCanvas, const Color(0xFFFAFAFA));
    expect(light.colors.bgSurface, const Color(0xFFFFFFFF));
    expect(light.colors.accent, const Color(0xFF18181B));
    expect(light.colors.textOnAccent, const Color(0xFFFFFFFF));
    expect(light.colors.dangerDot, const Color(0xFFE5484D));
    expect(light.elevation.card, isNotEmpty);

    expect(light.radius.iconRatio, 0.26);
    expect(light.layout.breakpointExpanded, 1024);
  });

  test('type scale: mobile body 17, Mac body 13, display w600 tabular', () {
    final mobile = buildAppTheme(
      Brightness.light,
      platform: TargetPlatform.iOS,
    ).extension<AppTokens>()!;
    final mac = buildAppTheme(
      Brightness.light,
      platform: TargetPlatform.macOS,
    ).extension<AppTokens>()!;
    expect(mobile.text.body.fontSize, 17);
    expect(mac.text.body.fontSize, 13);
    expect(mac.text.display.fontWeight, FontWeight.w600);
    expect(mac.text.display.letterSpacing, lessThan(0));
    expect(
      mac.text.display.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(mac.controlHeight, 28);
    expect(mobile.controlHeight, 44);
  });

  for (final (name, c) in [('light', lightColors), ('dark', darkColors)]) {
    test('$name: text and alert colours meet WCAG AA on surfaces', () {
      final AppColors k = c;
      for (final bg in [k.bgSurface, k.bgCanvas]) {
        expect(_contrast(k.textPrimary, bg), greaterThanOrEqualTo(4.5));
        expect(_contrast(k.textSecondary, bg), greaterThanOrEqualTo(4.5));
        expect(_contrast(k.dangerFg, bg), greaterThanOrEqualTo(3.0));
        expect(_contrast(k.warningFg, bg), greaterThanOrEqualTo(3.0));
        expect(_contrast(k.okFg, bg), greaterThanOrEqualTo(3.0));
      }
    });
  }
}
