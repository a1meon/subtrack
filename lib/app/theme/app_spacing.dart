import 'dart:ui' show lerpDouble;

/// Spacing tokens, 4pt grid (docs/design/01 §4). Only use these values.
class AppSpacing {
  const AppSpacing({
    required this.s1,
    required this.s2,
    required this.s3,
    required this.s4,
    required this.s5,
    required this.s6,
    required this.s8,
    required this.s10,
    required this.s12,
  });

  final double s1;
  final double s2;
  final double s3;
  final double s4;
  final double s5;
  final double s6;
  final double s8;
  final double s10;
  final double s12;

  static AppSpacing lerp(AppSpacing a, AppSpacing b, double t) {
    double l(double x, double y) => lerpDouble(x, y, t)!;
    return AppSpacing(
      s1: l(a.s1, b.s1),
      s2: l(a.s2, b.s2),
      s3: l(a.s3, b.s3),
      s4: l(a.s4, b.s4),
      s5: l(a.s5, b.s5),
      s6: l(a.s6, b.s6),
      s8: l(a.s8, b.s8),
      s10: l(a.s10, b.s10),
      s12: l(a.s12, b.s12),
    );
  }
}
