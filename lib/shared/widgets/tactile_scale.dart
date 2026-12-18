import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_motion.dart';

/// Tactile press feedback (`0.98x` scale-down on press, `springSnappy` rebound).
///
/// Uses [Listener] + [AnimatedBuilder] + [Transform.scale] so animation frames
/// run strictly on the GPU compositor without rebuilding [child].
/// Automatically disables scaling when Reduced Motion is enabled.
class TactileScale extends StatefulWidget {
  const TactileScale({
    super.key,
    required this.child,
    this.pressedScale = 0.98,
    this.enabled = true,
  });

  final Widget child;
  final double pressedScale;
  final bool enabled;

  @override
  State<TactileScale> createState() => _TactileScaleState();
}

class _TactileScaleState extends State<TactileScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: 1.0,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDown(PointerDownEvent _) {
    if (!widget.enabled || AppMotionV2.isReduced(context)) return;
    _controller.animateTo(
      widget.pressedScale,
      duration: AppMotionV2.press,
      curve: Curves.easeOut,
    );
  }

  void _onUpOrCancel() {
    if (!widget.enabled || AppMotionV2.isReduced(context)) {
      if (_controller.value != 1.0) _controller.value = 1.0;
      return;
    }
    _controller.animateWith(
      SpringSimulation(
        AppMotionV2.springSnappy,
        _controller.value,
        1.0,
        _controller.velocity,
        tolerance: AppMotionV2.unitTolerance,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      onPointerUp: (_) => _onUpOrCancel(),
      onPointerCancel: (_) => _onUpOrCancel(),
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) =>
            Transform.scale(scale: _controller.value, child: child),
      ),
    );
  }
}
