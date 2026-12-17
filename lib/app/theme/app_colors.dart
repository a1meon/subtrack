import 'dart:ui' show Color;

/// Colour tokens for one brightness (docs/design/01 §2, tokens.json).
class AppColors {
  const AppColors({
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgElevated,
    required this.bgSidebar,
    required this.bgSubtle,
    required this.borderDefault,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textOnAccent,
    required this.accent,
    required this.accentPressed,
    required this.accentSoft,
    required this.focusRing,
    required this.dangerFg,
    required this.dangerBg,
    required this.dangerSolid,
    required this.warningFg,
    required this.warningBg,
    required this.warningSolid,
    required this.okFg,
    required this.okBg,
    required this.okSolid,
    required this.chart,
    required this.chartOther,
  });

  final Color bgCanvas;
  final Color bgSurface;
  final Color bgElevated;
  final Color bgSidebar;
  final Color bgSubtle;
  final Color borderDefault;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textOnAccent;
  final Color accent;
  final Color accentPressed;
  final Color accentSoft;
  final Color focusRing;
  final Color dangerFg;
  final Color dangerBg;
  final Color dangerSolid;
  final Color warningFg;
  final Color warningBg;
  final Color warningSolid;
  final Color okFg;
  final Color okBg;
  final Color okSolid;

  /// Six categorical colours for the cost breakdown.
  final List<Color> chart;
  final Color chartOther;

  static AppColors lerp(AppColors a, AppColors b, double t) {
    Color c(Color x, Color y) => Color.lerp(x, y, t)!;
    return AppColors(
      bgCanvas: c(a.bgCanvas, b.bgCanvas),
      bgSurface: c(a.bgSurface, b.bgSurface),
      bgElevated: c(a.bgElevated, b.bgElevated),
      bgSidebar: c(a.bgSidebar, b.bgSidebar),
      bgSubtle: c(a.bgSubtle, b.bgSubtle),
      borderDefault: c(a.borderDefault, b.borderDefault),
      borderStrong: c(a.borderStrong, b.borderStrong),
      textPrimary: c(a.textPrimary, b.textPrimary),
      textSecondary: c(a.textSecondary, b.textSecondary),
      textTertiary: c(a.textTertiary, b.textTertiary),
      textOnAccent: c(a.textOnAccent, b.textOnAccent),
      accent: c(a.accent, b.accent),
      accentPressed: c(a.accentPressed, b.accentPressed),
      accentSoft: c(a.accentSoft, b.accentSoft),
      focusRing: c(a.focusRing, b.focusRing),
      dangerFg: c(a.dangerFg, b.dangerFg),
      dangerBg: c(a.dangerBg, b.dangerBg),
      dangerSolid: c(a.dangerSolid, b.dangerSolid),
      warningFg: c(a.warningFg, b.warningFg),
      warningBg: c(a.warningBg, b.warningBg),
      warningSolid: c(a.warningSolid, b.warningSolid),
      okFg: c(a.okFg, b.okFg),
      okBg: c(a.okBg, b.okBg),
      okSolid: c(a.okSolid, b.okSolid),
      chart: [
        for (var i = 0; i < a.chart.length && i < b.chart.length; i++)
          c(a.chart[i], b.chart[i]),
      ],
      chartOther: c(a.chartOther, b.chartOther),
    );
  }
}
