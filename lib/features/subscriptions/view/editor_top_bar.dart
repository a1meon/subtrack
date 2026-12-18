import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';

/// Sheet / panel title bar (V2.1): 「取消」 left in `textSecondary`,
/// title centred (`15.5px w600`), desktop 「保存」 right (`⌘↩`); mobile
/// moves the primary CTA to a sticky high-contrast bottom button.
class EditorTopBar extends StatelessWidget {
  const EditorTopBar({
    super.key,
    required this.title,
    required this.onCancel,
    required this.onSave,
    this.saving = false,
    this.showSave = true,
    this.cancelLabel = '取消',
  });

  final String title;
  final VoidCallback onCancel;
  final VoidCallback? onSave;
  final bool saving;
  final bool showSave;
  final String cancelLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final showTopSave = showSave && t.isDesktop;
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: EdgeInsets.symmetric(horizontal: t.space.s2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderHairline)),
      ),
      child: Row(
        children: [
          TextButton(
            onPressed: onCancel,
            child: Text(
              cancelLabel,
              style: t.text.body.copyWith(color: c.textSecondary),
            ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: t.text.headline.copyWith(
                  fontSize: t.isDesktop ? 14 : 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (showTopSave)
            Tooltip(
              message: '保存（⌘↩）',
              child: TextButton(
                onPressed: saving ? null : onSave,
                child: saving
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        '保存',
                        style: t.text.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: onSave == null ? c.textTertiary : c.accent,
                        ),
                      ),
              ),
            )
          else
            const SizedBox(width: 64),
        ],
      ),
    );
  }
}
