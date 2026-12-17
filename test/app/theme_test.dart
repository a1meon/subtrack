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
  test('light and dark themes carry tokens from tokens.json', () {
    final light = buildAppTheme(
      Brightness.light,
      platform: TargetPlatform.iOS,
    ).extension<AppTokens>()!;
    final dark = buildAppTheme(
      Brightness.dark,
      platform: TargetPlatform.iOS,
    ).extension<AppTokens>()!;
    expect(light.colors.accent, const Color(0xFF4F46E5));
    expect(dark.colors.accent, const Color(0xFF8B8CF8));
    expect(dark.elevation.card, isEmpty, reason: 'no shadows in dark mode');
    expect(light.layout.breakpointExpanded, 1024);
  });

  test('type scale: mobile body 17, Mac body 13', () {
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
    expect(mac.text.display.fontWeight, FontWeight.w700);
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
