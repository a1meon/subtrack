import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_button.dart';

/// Visual tone for [SyncStatusCard].
enum SyncCardTone { neutral, accent, ok, warning, danger }

/// Summary header at the top of the Cloud Sync page.
class SyncStatusCard extends StatelessWidget {
  const SyncStatusCard({
    super.key,
    required this.title,
    required this.tone,
    required this.icon,
    this.subtitle,
    this.spinning = false,
    this.actionLabel,
    this.onAction,
    this.actionLoading = false,
  });

  final String title;
  final String? subtitle;
  final SyncCardTone tone;
  final IconData icon;
  final bool spinning;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool actionLoading;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final (badgeBg, badgeFg) = switch (tone) {
      SyncCardTone.neutral => (c.bgSubtle, c.textSecondary),
      SyncCardTone.accent => (c.accentSoft, c.accent),
      SyncCardTone.ok => (c.okBg, c.okFg),
      SyncCardTone.warning => (c.warningBg, c.warningFg),
      SyncCardTone.danger => (c.dangerBg, c.dangerFg),
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: t.space.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: subtitle == null
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: t.isDesktop ? 36 : 40,
                      height: t.isDesktop ? 36 : 40,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(t.radius.sm),
                      ),
                      alignment: Alignment.center,
                      child: spinning
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: badgeFg,
                              ),
                            )
                          : ExcludeSemantics(
                              child: Icon(icon, size: 20, color: badgeFg),
                            ),
                    ),
                    SizedBox(width: t.space.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: t.text.headline),
                          if (subtitle != null && subtitle!.isNotEmpty) ...[
                            SizedBox(height: t.space.s1),
                            Text(
                              subtitle!,
                              style: t.text.subhead.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (actionLabel != null) ...[
                  SizedBox(height: t.space.s4),
                  Align(
                    alignment: t.isDesktop
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.center,
                    child: AppButton(
                      label: actionLabel!,
                      variant: tone == SyncCardTone.danger
                          ? AppButtonVariant.destructive
                          : AppButtonVariant.tinted,
                      loading: actionLoading,
                      expand: !t.isDesktop,
                      onPressed: onAction,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }
}
