import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_motion.dart';

/// Damped-spring inline accordion (`AppMotionV2.springSmooth`) with delayed
/// inner content fade+slide (`50ms` delay, `220ms decel`, `+6px -> 0`).
///
/// Unmounts [child] once fully collapsed so collapsed actions do not pollute
/// semantics or hit-testing. Degrades cleanly to `120ms` opacity fade under
/// Reduced Motion.
class SpringExpander extends StatefulWidget {
  const SpringExpander({
    super.key,
    required this.expanded,
    required this.child,
  });

  final bool expanded;
  final Widget child;

  @override
  State<SpringExpander> createState() => _SpringExpanderState();
}

class _SpringExpanderState extends State<SpringExpander>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: widget.expanded ? 1.0 : 0.0,
  )..addStatusListener(_onStatus);

  bool _mountedChild = false;

  @override
  void initState() {
    super.initState();
    _mountedChild = widget.expanded;
  }

  @override
  void didUpdateWidget(covariant SpringExpander oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded == widget.expanded) return;
    if (widget.expanded && !_mountedChild) {
      _mountedChild = true;
    }
    final target = widget.expanded ? 1.0 : 0.0;
    if (AppMotionV2.isReduced(context)) {
      _controller.animateTo(
        target,
        duration: AppMotionV2.reduced,
        curve: Curves.linear,
      );
    } else {
      _controller.animateWith(
        SpringSimulation(
          AppMotionV2.springSmooth,
          _controller.value,
          target,
          _controller.velocity,
          tolerance: AppMotionV2.unitTolerance,
        ),
      );
    }
  }

  void _onStatus(AnimationStatus status) {
    if (!widget.expanded && _controller.value <= 0.002 && _mountedChild) {
      if (mounted) {
        setState(() => _mountedChild = false);
      }
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedChild && !widget.expanded) {
      return const SizedBox.shrink();
    }
    final reduced = AppMotionV2.isReduced(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final factor = _controller.value.clamp(0.0, 1.0);
          if (factor <= 0.001 && !widget.expanded) {
            return const SizedBox.shrink();
          }
          // Inner content delays slightly behind expansion (~50ms / 340ms ≈ 0.15).
          final innerProgress = reduced
              ? factor
              : ((factor - 0.15) / 0.85).clamp(0.0, 1.0);
          final innerEased = reduced
              ? innerProgress
              : AppMotionV2.decel.transform(innerProgress);
          final dy = reduced ? 0.0 : (1.0 - innerEased) * 6.0;
          return ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: factor,
              child: Opacity(
                opacity: innerEased.clamp(0.0, 1.0),
                child: dy == 0.0
                    ? child
                    : Transform.translate(offset: Offset(0, dy), child: child),
              ),
            ),
          );
        },
      ),
    );
  }
}
