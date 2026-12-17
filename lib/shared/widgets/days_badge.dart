import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_text_styles.dart';
import '../../app/theme/app_tokens.dart';
import '../../domain/value_objects/alert_level.dart';
import 'alert_style.dart';

/// Days-left badge (docs/design/02 §3). `ok` has no fill and no icon to
/// stay quiet; the other levels have a tinted fill and a leading icon.
class DaysBadge extends StatelessWidget {
  const DaysBadge({super.key, required this.level, required this.label});

  final AlertLevel level;

  /// Already formatted, e.g. "3 天", "明天", "已暂停".
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = AlertStyle.of(level, t.colors);
    final quiet = level == AlertLevel.ok;
    final fg = quiet ? t.colors.textSecondary : style.fg;
    final textStyle = t.text.caption.tabular.copyWith(
      color: level == AlertLevel.muted ? t.colors.textTertiary : fg,
      fontWeight: quiet ? FontWeight.w500 : FontWeight.w600,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.isDesktop ? 20 : 22),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: quiet ? Colors.transparent : style.bg,
          borderRadius: BorderRadius.circular(t.radius.xs),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: quiet ? 0 : t.space.s2,
            vertical: 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!quiet) ...[
                Icon(style.icon, size: t.isDesktop ? 11 : 12, color: fg),
                const SizedBox(width: 3),
              ],
              Text(label, style: textStyle, maxLines: 1),
            ],
          ),
        ),
      ),
    );
  }
}
