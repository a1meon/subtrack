import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_motion.dart';

/// Tracks which item keys have already played their entrance for a given
/// [generationId], ensuring recycled list rows do NOT replay during scrolling,
/// while first paint and category/filter switches (`generationId++`) replay
/// cleanly.
class StaggeredRegistry {
  int _generationId = -1;
  final Set<Object> _played = {};

  bool claim(int generationId, Object itemKey) {
    if (_generationId != generationId) {
      _generationId = generationId;
      _played.clear();
    }
    return _played.add(itemKey);
  }
}

/// Staggered list item entrance (`320ms decel`, `opacity 0 -> 1`,
/// `translateY +12px -> 0`, staggered `min(index, 7) * 35ms`).
///
/// Uses a single [AnimationController] with an [Interval] (zero [Timer]s)
/// wrapped in a [RepaintBoundary] for 120Hz zero-jank rendering.
/// Under Reduced Motion, collapses to a `120ms` pure opacity fade with zero
/// translation or stagger delay.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.generationId = 0,
    this.itemKey,
    this.registry,
  });

  final int index;
  final int generationId;
  final Object? itemKey;
  final StaggeredRegistry? registry;
  final Widget child;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  double _startFraction = 0.0;
  bool _reduced = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _reduced = AppMotionV2.isReduced(context);
      _maybePlay(initial: true);
    }
  }

  @override
  void didUpdateWidget(covariant StaggeredEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.generationId != widget.generationId) {
      _reduced = AppMotionV2.isReduced(context);
      _maybePlay(initial: false);
    }
  }

  void _maybePlay({required bool initial}) {
    final key = widget.itemKey ?? widget.index;
    final shouldPlay =
        widget.registry?.claim(widget.generationId, key) ?? true;
    if (!shouldPlay && initial) {
      _startFraction = 0.0;
      _controller.value = 1.0;
      return;
    }
    if (!shouldPlay) {
      _controller.value = 1.0;
      return;
    }

    if (_reduced) {
      _startFraction = 0.0;
      _controller.duration = AppMotionV2.reduced;
      _controller.forward(from: 0.0);
      return;
    }

    final clampedIndex = widget.index.clamp(0, AppMotionV2.staggerCap - 1);
    final delayMs = clampedIndex * AppMotionV2.staggerStep.inMilliseconds;
    final totalMs = delayMs + AppMotionV2.entrance.inMilliseconds;
    _startFraction = delayMs / totalMs;
    _controller.duration = Duration(milliseconds: totalMs);
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotionV2.isReduced(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final v = _controller.value;
          if (v >= 1.0) return child!;
          final local = _startFraction >= 1.0
              ? 1.0
              : ((v - _startFraction) / (1.0 - _startFraction)).clamp(0.0, 1.0);
          final eased = reduced
              ? local
              : AppMotionV2.decel.transform(local);
          final dy = reduced ? 0.0 : (1.0 - eased) * 12.0;
          return Opacity(
            opacity: eased.clamp(0.0, 1.0),
            child: dy == 0.0
                ? child
                : Transform.translate(offset: Offset(0, dy), child: child),
          );
        },
      ),
    );
  }
}
