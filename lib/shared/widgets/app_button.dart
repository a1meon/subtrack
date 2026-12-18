import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import 'tactile_scale.dart';

/// Button styles from V2 Obsidian / Porcelain design system.
enum AppButtonVariant {
  /// `accent` fill, `text.onAccent` label.
  primary,

  /// `bg.subtle` fill with hairline border, `text.primary` label.
  secondary,

  /// `accent.soft` fill, `text.primary` label.
  tinted,

  /// `danger.bg` fill, `danger.fg` label.
  destructive,

  /// Solid red, for the confirm button of destructive dialogs.
  destructiveSolid,

  /// No fill, `text.primary` / `accent` label.
  text,
}

/// Token-styled button with V2 `0.98x` tactile press feedback.
/// Disabled = 40% opacity; [loading] swaps the label for a 16px spinner
/// without changing the width.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.secondary,
    this.icon,
    this.loading = false,
    this.large = false,
    this.expand = false,
    this.semanticLabel,
  });

  const AppButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.large = false,
    this.expand = false,
    this.semanticLabel,
  }) : variant = AppButtonVariant.primary;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;

  /// Bottom full-width button: 50 on mobile, 32 on Mac.
  final bool large;
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final (bg, fg, side) = switch (variant) {
      AppButtonVariant.primary => (c.accent, c.textOnAccent, BorderSide.none),
      AppButtonVariant.secondary => (
        c.bgSubtle,
        c.textPrimary,
        BorderSide(color: c.borderDefault),
      ),
      AppButtonVariant.tinted => (
        c.accentSoft,
        c.textPrimary,
        BorderSide(color: c.borderHairline),
      ),
      AppButtonVariant.destructive => (
        c.dangerBg,
        c.dangerFg,
        BorderSide.none,
      ),
      AppButtonVariant.destructiveSolid => (
        c.dangerSolid,
        const Color(0xFFFFFFFF),
        BorderSide.none,
      ),
      AppButtonVariant.text => (
        Colors.transparent,
        c.textPrimary,
        BorderSide.none,
      ),
    };
    final height = large ? (t.isDesktop ? 32.0 : 50.0) : t.controlHeight;
    final textStyle = (large && !t.isDesktop ? t.text.body : t.text.subhead)
        .copyWith(fontWeight: FontWeight.w500, color: fg);
    final enabled = onPressed != null && !loading;
    final labelRow = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: t.isDesktop ? 14 : 18, color: fg),
          SizedBox(width: t.space.s1 + 2),
        ],
        Flexible(
          child: Text(label, style: textStyle, textAlign: TextAlign.center),
        ),
      ],
    );
    final button = TextButton(
      onPressed: enabled ? onPressed : null,
      style: TextButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: bg,
        disabledForegroundColor: fg,
        overlayColor: fg,
        minimumSize: Size(expand ? double.infinity : height, height),
        padding: EdgeInsets.symmetric(
          horizontal: t.isDesktop ? t.space.s3 : t.space.s4,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radius.sm),
          side: side,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Visibility(
            visible: !loading,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: labelRow,
          ),
          if (loading)
            SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg),
            ),
        ],
      ),
    );
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      button: true,
      enabled: enabled,
      child: TactileScale(
        enabled: enabled,
        child: AnimatedOpacity(
          opacity: onPressed == null ? 0.4 : 1,
          duration: t.motion.fast,
          child: button,
        ),
      ),
    );
  }
}
