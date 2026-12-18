import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Legacy duration tokens retained on [AppTokens.motion].
class AppMotion {
  const AppMotion({required this.fast, required this.base, required this.slow});

  /// Hover, press, toggles; curve [fastCurve].
  final Duration fast;

  /// List insert/remove, segment switches; curve [baseCurve].
  final Duration base;

  /// Sheets and page transitions.
  final Duration slow;

  static const Curve fastCurve = AppMotionV2.standard;
  static const Curve baseCurve = AppMotionV2.decel;
}

/// V2 60/120Hz ProMotion physics & curve tokens (docs/design/v2-minimal-motion.md).
abstract final class AppMotionV2 {
  // 1. Signature easing curves
  /// Silky exponential deceleration (list entrance, odometer roll, glide-in).
  static const Curve decel = Cubic(0.22, 1.0, 0.36, 1.0);

  /// Subtle transitions (hover, colour, opacity, theme cross-fade).
  static const Curve standard = Cubic(0.25, 0.1, 0.25, 1.0);

  /// Crisp exit acceleration.
  static const Curve exit = Cubic(0.4, 0.0, 1.0, 1.0);

  // 2. Physical spring descriptions (mass = 1.0, zero cheap wobble)
  /// Snappy rebound (ζ ≈ 0.78): segmented thumb, period toggle, tactile press, swipe snap-back.
  static const SpringDescription springSnappy = SpringDescription(
    mass: 1.0,
    stiffness: 480.0,
    damping: 34.0,
  );

  /// Damped smooth (ζ ≈ 0.84): row accordion expansion, modal sheet lift, detail switch.
  static const SpringDescription springSmooth = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 30.0,
  );

  /// Gentle float (ζ ≈ 0.88): autofill bar, toast, frosted backdrop.
  static const SpringDescription springGentle = SpringDescription(
    mass: 1.0,
    stiffness: 220.0,
    damping: 26.0,
  );

  /// Settling tolerance for normalized [0..1] spring simulations.
  static const Tolerance unitTolerance = Tolerance(
    distance: 0.001,
    velocity: 0.005,
  );

  /// Settling tolerance for logical-pixel spring simulations (e.g. thumb x/width).
  static const Tolerance pixelTolerance = Tolerance(
    distance: 0.25,
    velocity: 0.5,
  );

  // 3. Standard durations
  static const Duration press = Duration(milliseconds: 90);
  static const Duration hover = Duration(milliseconds: 140);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration step = Duration(milliseconds: 260);
  static const Duration base = Duration(milliseconds: 280);
  static const Duration entrance = Duration(milliseconds: 320);
  static const Duration smooth = Duration(milliseconds: 360);
  static const Duration roll = Duration(milliseconds: 420);
  static const Duration reduced = Duration(milliseconds: 120);
  static const Duration staggerStep = Duration(milliseconds: 35);
  static const Duration digitStaggerStep = Duration(milliseconds: 18);
  static const int staggerCap = 8;

  /// True when the OS requests reduced motion (`MediaQuery.disableAnimations`).
  static bool isReduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Returns [reduced] when Reduced Motion is active, otherwise [normal].
  static Duration durationOf(BuildContext context, Duration normal) =>
      isReduced(context) ? reduced : normal;
}

/// Adapts a [SpringDescription] into a [Curve] for route/dialog transitions.
class SpringCurve extends Curve {
  SpringCurve(this.description, {this.horizonSeconds = 0.6})
    : _simulation = SpringSimulation(description, 0.0, 1.0, 0.0);

  final SpringDescription description;
  final double horizonSeconds;
  final SpringSimulation _simulation;

  @override
  double transformInternal(double t) {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;
    return _simulation.x(t * horizonSeconds);
  }
}
