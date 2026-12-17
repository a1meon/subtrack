import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';

/// Sheet / panel title bar: 「取消」 left, title centred, 「保存」 right
/// (disabled until required fields are filled; ⌘↩ on Mac).
class EditorTopBar extends StatelessWidget {
  const EditorTopBar({
    super.key,
    required this.title,
    required this.onCancel,
    required this.onSave,
    this.saving = false,
    this.showSave = true,
  });

  final String title;
  final VoidCallback onCancel;
  final VoidCallback? onSave;
  final bool saving;
  final bool showSave;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final label = t.isDesktop ? t.text.body : t.text.body;
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: EdgeInsets.symmetric(horizontal: t.space.s2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.colors.borderDefault)),
      ),
      child: Row(
        children: [
          TextButton(
            onPressed: onCancel,
            child: Text('取消', style: label.copyWith(color: t.colors.accent)),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: t.text.headline,
              ),
            ),
          ),
          if (showSave)
            Tooltip(
              message: t.isDesktop ? '保存（⌘↩）' : '保存',
              child: TextButton(
                onPressed: saving ? null : onSave,
                child: saving
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        '保存',
                        style: label.copyWith(
                          fontWeight: FontWeight.w600,
                          color: onSave == null
                              ? t.colors.textTertiary
                              : t.colors.accent,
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
