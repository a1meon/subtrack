import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_motion.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/app_tokens.dart';
import '../../domain/value_objects/alert_level.dart';

/// Minimalist V2 due-date status indicator (no tinted pill capsule).
///
/// - `> 3 天` or `已暂停`: plain silent `text.tertiary` label, zero dot/fill.
/// - `<= 3 天` or overdue (`AlertLevel.danger`): `6px` `dangerDot` + `dangerFg`
///   text. When `daysLeft <= 1` (`0` or `1` day, or overdue `<= 1`), plays a
///   gentle `2.4s` breathing halo for [pulseCycles] cycles (disabled under
///   Reduced Motion).
/// - Always exposes full [Semantics] so urgency is never colour-only.
class DaysBadge extends StatefulWidget {
  const DaysBadge({
    super.key,
    required this.level,
    required this.label,
    this.daysLeft,
    this.pulseCycles = 1,
    this.pulseDuration = const Duration(milliseconds: 2000),
  });

  final AlertLevel level;

  /// Already formatted, e.g. "2 天后", "14 天后", "已过期 1 天", "已暂停".
  final String label;

  /// Optional days-left integer used to decide breathing halo (`<= 1` day).
  final int? daysLeft;

  /// Number of gentle breathing cycles on mount (finite so widget tests
  /// using `pumpAndSettle` settle deterministically without leaking frames).
  final int pulseCycles;

  /// Duration of one breathing halo cycle.
  final Duration pulseDuration;

  @override
  State<DaysBadge> createState() => _DaysBadgeState();
}

class _DaysBadgeState extends State<DaysBadge>
    with SingleTickerProviderStateMixin {
  AnimationController? _pulseCtrl;
  int _completedCycles = 0;

  bool get _isUrgent =>
      widget.level == AlertLevel.danger ||
      (widget.daysLeft != null &&
          widget.daysLeft! <= 3 &&
          widget.level != AlertLevel.muted);

  bool get _shouldPulse =>
      _isUrgent &&
      widget.daysLeft != null &&
      widget.daysLeft! <= 1 &&
      widget.pulseCycles > 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant DaysBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level ||
        oldWidget.daysLeft != widget.daysLeft ||
        oldWidget.pulseCycles != widget.pulseCycles) {
      _completedCycles = 0;
      _syncPulse();
    }
  }

  void _syncPulse() {
    final reduced = AppMotionV2.isReduced(context);
    if (!_shouldPulse || reduced) {
      _pulseCtrl?.stop();
      _pulseCtrl?.value = 0.0;
      return;
    }
    _pulseCtrl ??=
        AnimationController(vsync: this, duration: widget.pulseDuration)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              _completedCycles++;
              if (_completedCycles < widget.pulseCycles && mounted) {
                _pulseCtrl?.forward(from: 0.0);
              }
            }
          });
    if (!_pulseCtrl!.isAnimating && _completedCycles < widget.pulseCycles) {
      _pulseCtrl!.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _pulseCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final urgent = _isUrgent;
    final muted = widget.level == AlertLevel.muted;
    final textStyle = t.text.caption.tabular.copyWith(
      color: urgent ? c.dangerFg : c.textTertiary,
      fontWeight: FontWeight.w500,
    );

    final semanticPrefix = urgent
        ? '即将到期，'
        : muted
        ? '已暂停，'
        : '';

    Widget dotWidget = Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: c.dangerDot, shape: BoxShape.circle),
    );

    final ctrl = _pulseCtrl;
    if (urgent && ctrl != null && !AppMotionV2.isReduced(context)) {
      dotWidget = AnimatedBuilder(
        animation: ctrl,
        child: dotWidget,
        builder: (context, child) {
          // Smooth sine bell curve over 2.4s: 0 -> 1 -> 0.
          final wave = math.sin(ctrl.value * math.pi).clamp(0.0, 1.0);
          return SizedBox(
            width: 12,
            height: 12,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (wave > 0.01)
                  Transform.scale(
                    scale: 1.0 + wave * 0.9,
                    child: Opacity(
                      opacity: (1.0 - wave * 0.85) * 0.38,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: c.dangerDot,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                child!,
              ],
            ),
          );
        },
      );
    }

    return Semantics(
      label: '$semanticPrefix${widget.label}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (urgent) ...[dotWidget, const SizedBox(width: 5)],
          Text(widget.label, style: textStyle, maxLines: 1),
        ],
      ),
    );
  }
}
