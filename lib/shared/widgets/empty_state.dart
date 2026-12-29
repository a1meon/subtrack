import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';

/// Empty / error placeholder (docs/design/02 §11): 64px line icon in
/// `text.tertiary`, `title2` title, `callout` message, primary action and
/// an optional secondary link.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.secondary,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final Widget? secondary;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: t.space.s10,
        horizontal: t.space.s6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              icon,
              size: 48,
              color: iconColor ?? t.colors.textTertiary,
            ),
          ),
          SizedBox(height: t.space.s4),
          Semantics(
            header: true,
            child: Text(
              title,
              style: t.text.title2.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ),
          if (message != null) ...[
            SizedBox(height: t.space.s2),
            Text(
              message!,
              style: t.text.callout.copyWith(color: t.colors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[SizedBox(height: t.space.s6), action!],
          if (secondary != null) ...[SizedBox(height: t.space.s3), secondary!],
        ],
      ),
    );
  }
}
