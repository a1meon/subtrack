import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import 'app_button.dart';

/// Two-button confirmation. [destructive] uses a solid red confirm button
/// (docs/design/02 §6). Returns true when confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String cancelLabel = '取消',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      final t = context.tokens;
      return AlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actionsPadding: EdgeInsets.fromLTRB(
          t.space.s5,
          0,
          t.space.s5,
          t.space.s5,
        ),
        actions: [
          AppButton(
            label: cancelLabel,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          AppButton(
            label: confirmLabel,
            variant: destructive
                ? AppButtonVariant.destructiveSolid
                : AppButtonVariant.primary,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
