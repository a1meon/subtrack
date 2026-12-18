import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';

/// Progressive-tension horizontal swipe gesture for mobile subscription rows.
///
/// - Tracks 1:1 up to `84px`, then applies `0.35` damping resistance.
/// - Crossing the `70px` left-swipe threshold triggers
///   [HapticFeedback.mediumImpact] once and pops the `↻ 续费 +1 期` pill from
///   scale `0.85` to `1.0`.
/// - On release, snaps back smoothly via `AppMotionV2.springSnappy` and runs
///   [onRenew] (left) or [onDelete] (right) when armed.
class SwipeRenewContainer extends StatefulWidget {
  const SwipeRenewContainer({
    super.key,
    required this.child,
    required this.onRenew,
    this.onDelete,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback onRenew;
  final VoidCallback? onDelete;
  final bool enabled;

  /// Distance where 1:1 tracking transitions to `0.35` progressive damping.
  static const double linearLimit = 84.0;

  /// Distance required to arm the swipe-left renew action (within 68–72px spec).
  static const double renewThreshold = 70.0;

  /// Distance required to arm the optional swipe-right delete action.
  static const double deleteThreshold = 72.0;

  static const double dampingFactor = 0.35;

  @override
  State<SwipeRenewContainer> createState() => _SwipeRenewContainerState();
}

class _SwipeRenewContainerState extends State<SwipeRenewContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _offsetCtrl = AnimationController.unbounded(
    vsync: this,
    value: 0.0,
  );
  double _rawDrag = 0.0;
  bool _armedLeft = false;
  bool _armedRight = false;

  @override
  void dispose() {
    _offsetCtrl.dispose();
    super.dispose();
  }

  double _applyTension(double raw) {
    final sign = raw < 0 ? -1.0 : 1.0;
    final abs = raw.abs();
    if (abs <= SwipeRenewContainer.linearLimit) return raw;
    return sign *
        (SwipeRenewContainer.linearLimit +
            (abs - SwipeRenewContainer.linearLimit) *
                SwipeRenewContainer.dampingFactor);
  }

  void _onDragStart(DragStartDetails _) {
    if (!widget.enabled) return;
    _offsetCtrl.stop();
    _rawDrag = _offsetCtrl.value;
    _armedLeft = false;
    _armedRight = false;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled) return;
    final nextRaw = _rawDrag + details.delta.dx;
    if (nextRaw > 0 && widget.onDelete == null) {
      _rawDrag = 0;
      _offsetCtrl.value = 0;
      return;
    }
    _rawDrag = nextRaw;
    final visual = _applyTension(_rawDrag);
    _offsetCtrl.value = visual;

    final nowLeft = visual <= -SwipeRenewContainer.renewThreshold;
    if (nowLeft && !_armedLeft) {
      _armedLeft = true;
      HapticFeedback.mediumImpact();
    } else if (!nowLeft && _armedLeft) {
      _armedLeft = false;
    }

    final nowRight =
        widget.onDelete != null &&
        visual >= SwipeRenewContainer.deleteThreshold;
    if (nowRight && !_armedRight) {
      _armedRight = true;
      HapticFeedback.mediumImpact();
    } else if (!nowRight && _armedRight) {
      _armedRight = false;
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (!widget.enabled) return;
    final triggerRenew = _armedLeft;
    final triggerDelete = _armedRight;
    _armedLeft = false;
    _armedRight = false;
    _rawDrag = 0.0;

    final reduced = AppMotionV2.isReduced(context);
    if (reduced) {
      _offsetCtrl.animateTo(
        0.0,
        duration: AppMotionV2.reduced,
        curve: Curves.linear,
      );
    } else {
      _offsetCtrl.animateWith(
        SpringSimulation(
          AppMotionV2.springSnappy,
          _offsetCtrl.value,
          0.0,
          details.velocity.pixelsPerSecond.dx.clamp(-800.0, 800.0),
          tolerance: AppMotionV2.pixelTolerance,
        ),
      );
    }

    if (triggerRenew) {
      widget.onRenew();
    } else if (triggerDelete) {
      widget.onDelete?.call();
    }
  }

  void _onDragCancel() {
    _armedLeft = false;
    _armedRight = false;
    _rawDrag = 0.0;
    _offsetCtrl.animateWith(
      SpringSimulation(
        AppMotionV2.springSnappy,
        _offsetCtrl.value,
        0.0,
        0.0,
        tolerance: AppMotionV2.pixelTolerance,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final t = context.tokens;
    final c = t.colors;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _onDragStart,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: _onDragCancel,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _offsetCtrl,
          child: widget.child,
          builder: (context, child) {
            final dx = _offsetCtrl.value;
            final showBg = dx.abs() > 0.5;
            final leftProgress = (-dx / SwipeRenewContainer.renewThreshold)
                .clamp(0.0, 1.0);
            final rightProgress = (dx / SwipeRenewContainer.deleteThreshold)
                .clamp(0.0, 1.0);
            final leftReady = dx <= -SwipeRenewContainer.renewThreshold;
            final rightReady = dx >= SwipeRenewContainer.deleteThreshold;

            return Stack(
              children: [
                if (showBg)
                  Positioned.fill(
                    child: ColoredBox(
                      color: c.bgSubtle,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: t.space.s4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (dx > 0 && widget.onDelete != null)
                              _ActionPill(
                                icon: Icons.delete_outline_rounded,
                                label: '删除',
                                progress: rightProgress,
                                ready: rightReady,
                                background: c.dangerSolid,
                                foreground: const Color(0xFFFFFFFF),
                              )
                            else
                              const SizedBox.shrink(),
                            if (dx < 0)
                              _ActionPill(
                                icon: Icons.refresh_rounded,
                                label: '续费 +1 期',
                                progress: leftProgress,
                                ready: leftReady,
                                background: c.accent,
                                foreground: c.textOnAccent,
                              )
                            else
                              const SizedBox.shrink(),
                          ],
                        ),
                      ),
                    ),
                  ),
                Transform.translate(offset: Offset(dx, 0), child: child),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.progress,
    required this.ready,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final double progress;
  final bool ready;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final scale = ready ? 1.0 : (0.85 + 0.12 * progress);
    final opacity = ready ? 1.0 : (0.4 + 0.45 * progress);
    return AnimatedScale(
      scale: scale,
      duration: AppMotionV2.fast,
      curve: AppMotionV2.decel,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(t.radius.full),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: 5),
              Text(
                label,
                style: t.text.caption.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
