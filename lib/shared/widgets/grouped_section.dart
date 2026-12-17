import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import 'app_card.dart';

/// iOS-Settings style group (docs/design/02 §7): optional header above the
/// card, rows separated by 1px dividers inset by [dividerInset], optional
/// footnote below.
class GroupedSection extends StatelessWidget {
  const GroupedSection({
    super.key,
    required this.children,
    this.title,
    this.trailing,
    this.titleColor,
    this.footer,
    this.dividerInset,
    this.bottomSpacing = true,
  });

  final List<Widget> children;
  final String? title;

  /// Right side of the header, e.g. a count.
  final String? trailing;
  final Color? titleColor;
  final String? footer;

  /// Defaults to 16 (`space.4`).
  final double? dividerInset;
  final bool bottomSpacing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final headerStyle = t.text.footnote.copyWith(
      color: titleColor ?? t.colors.textSecondary,
      fontWeight: titleColor != null ? FontWeight.w600 : null,
    );
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: dividerInset ?? t.space.s4,
            ),
            child: const Divider(),
          ),
        );
      }
      rows.add(children[i]);
    }
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing ? t.space.s5 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Semantics(
              header: true,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  t.space.s1,
                  0,
                  t.space.s1,
                  t.space.s2,
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(title!, style: headerStyle)),
                    if (trailing != null) Text(trailing!, style: headerStyle),
                  ],
                ),
              ),
            ),
          AppCard(child: Column(children: rows)),
          if (footer != null)
            Padding(
              padding: EdgeInsets.fromLTRB(
                t.space.s1,
                t.space.s2,
                t.space.s1,
                0,
              ),
              child: Text(
                footer!,
                style: t.text.footnote.copyWith(color: t.colors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

/// One row of a [GroupedSection]: label on the left, value or control on
/// the right. Min height 48 (mobile) / 36 (Mac); grows with text scale.
class FormRow extends StatelessWidget {
  const FormRow({
    super.key,
    required this.label,
    this.value,
    this.trailing,
    this.onTap,
    this.showChevron = false,
    this.labelColor,
    this.leading,
    this.semanticLabel,
  });

  final String label;

  /// Secondary text on the right.
  final String? value;

  /// Control on the right (switch, segmented control…); after [value].
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;
  final Color? labelColor;
  final Widget? leading;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.formRowHeight),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: t.space.s4,
          vertical: t.space.s1 + 2,
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, SizedBox(width: t.space.s3)],
            Expanded(
              child: Text(
                label,
                style: t.text.body.copyWith(color: labelColor),
              ),
            ),
            if (value != null)
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(left: t.space.s3),
                  child: Text(
                    value!,
                    textAlign: TextAlign.end,
                    style: t.text.body.copyWith(color: t.colors.textSecondary),
                  ),
                ),
              ),
            if (trailing != null) ...[SizedBox(width: t.space.s2), trailing!],
            if (showChevron)
              Padding(
                padding: EdgeInsets.only(left: t.space.s1),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: t.colors.textTertiary,
                ),
              ),
          ],
        ),
      ),
    );
    final row = onTap == null ? content : InkWell(onTap: onTap, child: content);
    return Semantics(label: semanticLabel, button: onTap != null, child: row);
  }
}
