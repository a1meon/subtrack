import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';

/// Sheet / panel title bar (V2.1):
/// - Step 1 / root: 「取消」 left in `textSecondary`.
/// - Sub-steps: high-sensitivity `‹ 返回` left (`>= 48×44pt` hit target) so
///   the user can always step back cleanly, plus an optional subtle close
///   button on the right when desktop save is not shown.
/// - Title centred (`15.5px w600` mobile / `14px w600` desktop).
class EditorTopBar extends StatelessWidget {
  const EditorTopBar({
    super.key,
    required this.title,
    required this.onCancel,
    required this.onSave,
    this.saving = false,
    this.showSave = true,
    this.showBack = false,
    this.onClose,
    this.cancelLabel = '取消',
  });

  final String title;

  /// Invoked when tapping the left action (`‹ 返回` when [showBack] is true,
  /// otherwise [cancelLabel]).
  final VoidCallback onCancel;
  final VoidCallback? onSave;
  final bool saving;
  final bool showSave;

  /// When true, renders `‹ 返回` on the left instead of [cancelLabel].
  final bool showBack;

  /// Optional right-side close action shown on sub-steps when top save is off.
  final VoidCallback? onClose;
  final String cancelLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final showTopSave = showSave && t.isDesktop;

    final Widget leading = showBack
        ? TextButton(
            key: const ValueKey('editor_back_button'),
            onPressed: onCancel,
            style: TextButton.styleFrom(
              foregroundColor: c.textPrimary,
              minimumSize: const Size(64, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 15,
                  color: c.textPrimary,
                ),
                const SizedBox(width: 2),
                Text(
                  '返回',
                  style: t.text.body.copyWith(
                    fontSize: t.isDesktop ? 13.5 : 15,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          )
        : TextButton(
            key: const ValueKey('editor_cancel_button'),
            onPressed: onCancel,
            style: TextButton.styleFrom(
              minimumSize: const Size(56, 44),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: Text(
              cancelLabel,
              style: t.text.body.copyWith(color: c.textSecondary),
            ),
          );

    final Widget trailing;
    if (showTopSave) {
      trailing = Tooltip(
        message: '保存（⌘↩）',
        child: TextButton(
          onPressed: saving ? null : onSave,
          style: TextButton.styleFrom(
            backgroundColor: onSave == null ? c.bgSubtle : c.accent,
            foregroundColor: c.textOnAccent,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            minimumSize: const Size(56, 32),
          ),

          child: saving
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  '保存',
                  style: t.text.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: onSave == null ? c.textTertiary : c.textOnAccent,
                  ),
                ),
        ),
      );
    } else if (showBack && onClose != null) {
      trailing = SizedBox(
        width: 64,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton(
            key: const ValueKey('editor_close_button'),
            tooltip: '关闭',
            onPressed: onClose,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: Icon(Icons.close_rounded, size: 18, color: c.textSecondary),
          ),
        ),
      );
    } else {
      trailing = const SizedBox(width: 64);
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: EdgeInsets.symmetric(horizontal: t.space.s2),
      decoration: BoxDecoration(
        color: c.bgCanvas,
        border: Border(
          bottom: BorderSide(
            color: c.borderHairline,
            width: t.isDesktop ? 1 : 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          leading,
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.text.headline.copyWith(
                  fontSize: t.isDesktop ? 14 : 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
