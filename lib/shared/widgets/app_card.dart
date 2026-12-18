import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';

/// Surface card (V2 Obsidian Dark Pro & Porcelain Light):
/// - `bg.surface` + `radius.md` (16px; summary card uses `radius.lg` 20px)
/// - Dark mode: no heavy drop shadows; `1px border.hairline` + subtle top
///   specular rim highlight (`border.specular`)
/// - Light mode: `1px border.hairline` + ultra-subtle `elevation.card` shadow.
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

  /// Defaults to `radius.md` (16px); the summary card uses `radius.lg` (20px).
  final double? radius;
  final VoidCallback? onTap;
  final Color? color;

  /// Overrides the default border (e.g. the selection outline).
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final r = BorderRadius.circular(radius ?? t.radius.md);
    final border = borderColor ?? c.borderHairline;

    Widget content = Padding(padding: padding ?? EdgeInsets.zero, child: child);
    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: r,
        hoverColor: c.bgHover,
        child: content,
      );
    }

    return Container(
      decoration: BoxDecoration(borderRadius: r, boxShadow: t.elevation.card),
      foregroundDecoration: t.isDark && borderColor == null
          ? BoxDecoration(
              borderRadius: r,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.borderSpecular, const Color(0x00FFFFFF)],
                stops: const [0.0, 0.04],
              ),
            )
          : null,
      child: Material(
        color: color ?? c.bgSurface,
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
