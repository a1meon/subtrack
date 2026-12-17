import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';

/// Segmented control (docs/design/02 §7, mockups `.seg`): `bg.subtle`
/// track, selected segment on `bg.surface` (dark: `border.strong`).
/// Each segment is a focusable button announced with its selected state.
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.dense = false,
    this.semanticLabel,
  });

  final List<(T, String)> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  /// Inline variant inside form rows (`.mini-seg`).
  final bool dense;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final outer = dense ? 8.0 : t.radius.sm;
    final inner = dense ? 6.0 : 8.0;
    final items = [
      for (final (value, label) in segments)
        _Segment(
          label: label,
          selected: value == selected,
          dense: dense,
          radius: inner,
          onTap: () => onChanged(value),
        ),
    ];
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: c.bgSubtle,
          borderRadius: BorderRadius.circular(outer),
        ),
        child: dense
            ? Row(mainAxisSize: MainAxisSize.min, children: items)
            : Row(children: [for (final i in items) Expanded(child: i)]),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.dense,
    required this.radius,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool dense;
  final double radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final style = (dense || t.isDesktop ? t.text.footnote : t.text.subhead)
        .copyWith(
          color: selected ? c.textPrimary : c.textSecondary,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: AnimatedContainer(
          duration: t.motion.fast,
          constraints: BoxConstraints(
            minHeight: dense ? 24 : (t.isDesktop ? 24 : 32),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: dense ? t.space.s2 : t.space.s2,
            vertical: dense ? 3 : t.space.s1 + 2,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? (t.isDark ? c.borderStrong : c.bgSurface)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(radius),
            boxShadow: selected ? t.elevation.card : null,
          ),
          child: Text(label, style: style, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
