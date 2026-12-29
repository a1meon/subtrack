import 'package:flutter/painting.dart';

import '../env.dart';
import 'app_type_scale.dart';

/// Semantic text styles built from an [AppTypeScale] (V2 typography).
///
/// Every style defaults to `text.primary`; use `copyWith(color: …)` for the
/// secondary/tertiary colours. Amounts, day counts and category counters
/// enforce [TextStyleNumbers.tabular] (`FontFeature.tabularFigures()`).
class AppTextStyles {
  const AppTextStyles({
    required this.display,
    required this.largeTitle,
    required this.title1,
    required this.title2,
    required this.headline,
    required this.body,
    required this.callout,
    required this.subhead,
    required this.footnote,
    required this.caption,
  });

  factory AppTextStyles.fromScale(AppTypeScale scale, Color color) {
    TextStyle s(TypeSpec t) => TextStyle(
      fontFamily: AppEnv.standalone ? 'PingFang SC' : null,
      fontSize: t.fontSize,
      height: t.lineHeight / t.fontSize,
      fontWeight: FontWeight.values[(t.weight ~/ 100) - 1],
      color: color,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final isMobileScale = scale.display.fontSize >= 40;
    return AppTextStyles(
      display: s(scale.display).copyWith(
        letterSpacing: isMobileScale ? -1.6 : -1.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      largeTitle: s(scale.largeTitle)
          .copyWith(letterSpacing: isMobileScale ? -0.7 : -0.5),
      title1: s(scale.title1).copyWith(letterSpacing: -0.4),
      title2: s(scale.title2).copyWith(letterSpacing: -0.3),
      headline: s(scale.headline).copyWith(letterSpacing: -0.15),
      body: s(scale.body),
      callout: s(scale.callout),
      subhead: s(scale.subhead),
      footnote: s(scale.footnote).copyWith(letterSpacing: 0.1),
      caption: s(scale.caption).copyWith(letterSpacing: 0.1),
    );
  }

  /// Monthly / yearly total on the summary card.
  final TextStyle display;

  /// Page large title (home "订阅").
  final TextStyle largeTitle;

  /// Platform name on the detail page.
  final TextStyle title1;

  /// Sheet titles, secondary currencies on the summary card.
  final TextStyle title2;

  /// List row titles, group titles.
  final TextStyle headline;
  final TextStyle body;
  final TextStyle callout;

  /// List row subtitles.
  final TextStyle subhead;
  final TextStyle footnote;

  /// Badges, day counts, category counters.
  final TextStyle caption;

  static AppTextStyles lerp(AppTextStyles a, AppTextStyles b, double t) {
    TextStyle l(TextStyle x, TextStyle y) => TextStyle.lerp(x, y, t)!;
    return AppTextStyles(
      display: l(a.display, b.display),
      largeTitle: l(a.largeTitle, b.largeTitle),
      title1: l(a.title1, b.title1),
      title2: l(a.title2, b.title2),
      headline: l(a.headline, b.headline),
      body: l(a.body, b.body),
      callout: l(a.callout, b.callout),
      subhead: l(a.subhead, b.subhead),
      footnote: l(a.footnote, b.footnote),
      caption: l(a.caption, b.caption),
    );
  }
}

/// Tabular figures for amounts, day counts and category counters.
extension TextStyleNumbers on TextStyle {
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
