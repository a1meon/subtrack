import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';

/// Surface card: `bg.surface`, `radius.md`, `elevation.1` in light mode and
/// a 1px `border.default` instead of a shadow in dark mode (01 §6).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.radius,
    this.onTap,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// Defaults to `radius.md`; the summary card uses `radius.lg`.
  final double? radius;
  final VoidCallback? onTap;
  final Color? color;

  /// Overrides the default border (e.g. the accent selection outline).
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final r = BorderRadius.circular(radius ?? t.radius.md);
    final border =
        borderColor ?? (t.isDark ? t.colors.borderDefault : Colors.transparent);
    Widget content = Padding(padding: padding ?? EdgeInsets.zero, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, borderRadius: r, child: content);
    }
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: t.elevation.card),
      child: Material(
        color: color ?? t.colors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: r,
          side: BorderSide(color: border, width: borderWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}
