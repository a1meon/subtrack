import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import 'adaptive.dart';

/// Short confirmation at the bottom (docs/design/02 §10): 2.5s by default,
/// optional action such as「撤销」. On wide windows it sits bottom-right.
void showToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final t = context.tokens;
  final width = MediaQuery.sizeOf(context).width;
  final wide = !windowClassOf(context).isCompact;
  const toastWidth = 360.0;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration:
            duration ??
            (actionLabel != null
                ? const Duration(seconds: 5)
                : const Duration(milliseconds: 2500)),
        margin: wide
            ? EdgeInsets.only(
                left: width - toastWidth - t.space.s5,
                right: t.space.s5,
                bottom: t.space.s5,
              )
            : EdgeInsets.fromLTRB(t.space.s4, 0, t.space.s4, t.space.s4),
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
      ),
    );
}
