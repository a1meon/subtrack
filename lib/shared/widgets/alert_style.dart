import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../domain/value_objects/alert_level.dart';

/// Colours, icon and spoken word for an [AlertLevel] (docs/design/01 §2.2).
/// Alerts are always colour + icon + text, never colour alone.
class AlertStyle {
  const AlertStyle({
    required this.fg,
    required this.bg,
    required this.solid,
    required this.icon,
    required this.spoken,
  });

  factory AlertStyle.of(AlertLevel level, AppColors c) => switch (level) {
    AlertLevel.danger => AlertStyle(
      fg: c.dangerFg,
      bg: c.dangerBg,
      solid: c.dangerSolid,
      icon: Icons.error_rounded,
      spoken: '紧急',
    ),
    AlertLevel.warning => AlertStyle(
      fg: c.warningFg,
      bg: c.warningBg,
      solid: c.warningSolid,
      icon: Icons.watch_later_rounded,
      spoken: '即将到期',
    ),
    AlertLevel.ok => AlertStyle(
      fg: c.okFg,
      bg: c.okBg,
      solid: c.okSolid,
      icon: Icons.check_circle_rounded,
      spoken: '正常',
    ),
    AlertLevel.muted => AlertStyle(
      fg: c.textTertiary,
      bg: c.bgSubtle,
      solid: c.borderStrong,
      icon: Icons.pause_circle_outline_rounded,
      spoken: '已暂停',
    ),
  };

  /// Foreground text/icon colour.
  final Color fg;

  /// Badge / banner background.
  final Color bg;

  /// Bars and dots.
  final Color solid;
  final IconData icon;

  /// Word appended to screen-reader labels ("紧急").
  final String spoken;
}

/// Whether [level] gets the 3px colour bar on list rows (02 §2).
bool showsAlertBar(AlertLevel level) =>
    level == AlertLevel.danger || level == AlertLevel.warning;
