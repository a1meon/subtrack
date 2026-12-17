import 'dart:ui' show lerpDouble;

/// Corner radius tokens (docs/design/01 §5).
class AppRadii {
  const AppRadii({
    required this.xs,
    required this.sm,
    required this.md,
    required this.lg,
    required this.full,
    required this.iconRatio,
  });

  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double full;

  /// Platform icon radius = side × [iconRatio].
  final double iconRatio;

  double icon(double side) => side * iconRatio;

  static AppRadii lerp(AppRadii a, AppRadii b, double t) {
    double l(double x, double y) => lerpDouble(x, y, t)!;
    return AppRadii(
      xs: l(a.xs, b.xs),
      sm: l(a.sm, b.sm),
      md: l(a.md, b.md),
      lg: l(a.lg, b.lg),
      full: l(a.full, b.full),
      iconRatio: l(a.iconRatio, b.iconRatio),
    );
  }
}
