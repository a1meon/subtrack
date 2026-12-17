import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';

/// Banner tones (docs/design/02 §10).
enum BannerTone { warning, accent, neutral, danger }

/// Persistent page-top banner: tinted background, leading icon, message
/// and an optional action ("去开启 ›"). Announced as a live region.
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.message,
    this.tone = BannerTone.warning,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final BannerTone tone;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final (bg, fg, defaultIcon) = switch (tone) {
      BannerTone.warning => (c.warningBg, c.warningFg, Icons.warning_rounded),
      BannerTone.accent => (c.accentSoft, c.accent, Icons.info_rounded),
      BannerTone.neutral => (
        c.bgSubtle,
        c.textSecondary,
        Icons.cloud_off_rounded,
      ),
      BannerTone.danger => (c.dangerBg, c.dangerFg, Icons.error_rounded),
    };
    final style = t.text.subhead.copyWith(color: fg);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(t.radius.sm + 2),
        child: InkWell(
          borderRadius: BorderRadius.circular(t.radius.sm + 2),
          onTap: onAction,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: t.space.s3 + 2,
              vertical: t.space.s3,
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(icon ?? defaultIcon, size: 18, color: fg),
                ),
                SizedBox(width: t.space.s2 + 2),
                Expanded(child: Text(message, style: style)),
                if (actionLabel != null) ...[
                  SizedBox(width: t.space.s2),
                  Text(
                    '$actionLabel ›',
                    style: style.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
