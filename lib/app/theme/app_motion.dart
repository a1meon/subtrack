import 'package:flutter/animation.dart';

/// Motion tokens (docs/design/01 §7).
class AppMotion {
  const AppMotion({required this.fast, required this.base, required this.slow});

  /// Hover, press, toggles; curve [fastCurve].
  final Duration fast;

  /// List insert/remove, segment switches; curve [baseCurve].
  final Duration base;

  /// Sheets and page transitions.
  final Duration slow;

  static const Curve fastCurve = Curves.easeOut;
  static const Curve baseCurve = Cubic(0.2, 0, 0, 1);
}
