import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_text_styles.dart';
import '../../app/theme/app_tokens.dart';

/// Frameless editorial section (V2.1): optional quiet header above, rows
/// directly on `bgCanvas` separated by hairline dividers inset by
/// [dividerInset], optional footnote below.
class GroupedSection extends StatelessWidget {
  const GroupedSection({
    super.key,
    required this.children,
    this.title,
    this.trailing,
    this.titleColor,
    this.footer,
    this.dividerInset = 0,
    this.topBorder = false,
    this.bottomBorder = false,
    this.bottomSpacing = true,
  });

  final List<Widget> children;
  final String? title;

  /// Right side of the header, e.g. a count.
  final String? trailing;
  final Color? titleColor;
  final String? footer;

  /// Left inset for row-to-row dividers. Defaults to `0` (flush with section
  /// edge); pass `30` for rows with an 18px leading icon.
  final double dividerInset;
  final bool topBorder;
  final bool bottomBorder;
  final bool bottomSpacing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final headerStyle = t.text.footnote.copyWith(
      color: titleColor ?? t.colors.textTertiary,
      fontWeight: FontWeight.w500,
    );
    final rows = <Widget>[];
    if (topBorder && children.isNotEmpty) {
      rows.add(const Divider());
    }
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          Padding(
            padding: EdgeInsetsDirectional.only(start: dividerInset),
            child: const Divider(),
          ),
        );
      }
      rows.add(children[i]);
    }
    if (bottomBorder && children.isNotEmpty) {
      rows.add(const Divider());
    }
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing ? t.space.s6 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Semantics(
              header: true,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: t.isDesktop ? t.space.s1 : t.space.s2,
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(title!, style: headerStyle)),
                    if (trailing != null)
                      Text(trailing!, style: headerStyle.tabular),
                  ],
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rows,
          ),
          if (footer != null)
            Padding(
              padding: EdgeInsets.only(top: t.space.s2),
              child: Text(
                footer!,
                style: t.text.footnote.copyWith(color: t.colors.textTertiary),
              ),
            ),
        ],
      ),
    );
  }
}

/// One row of a [GroupedSection]: label on the left, value or control on
/// the right. Min height 48 (mobile) / 38 (Mac); grows with text scale.
class FormRow extends StatelessWidget {
  const FormRow({
    super.key,
    required this.label,
    this.value,
    this.valueColor,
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
  final Color? valueColor;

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
    final minHeight = t.isDesktop ? 38.0 : 48.0;
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s1 + 2),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: (t.isDesktop ? t.text.body : t.text.callout).tabular
                        .copyWith(color: valueColor ?? t.colors.textSecondary),
                  ),
                ),
              ),
            if (trailing != null) ...[SizedBox(width: t.space.s2), trailing!],
            if (showChevron)
              Padding(
                padding: EdgeInsets.only(left: t.space.s1),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: t.colors.textTertiary,
                ),
              ),
          ],
        ),
      ),
    );
    final row = onTap == null
        ? content
        : InkWell(
            borderRadius: BorderRadius.circular(t.radius.xs),
            onTap: onTap,
            child: content,
          );
    return Semantics(label: semanticLabel, button: onTap != null, child: row);
  }
}
