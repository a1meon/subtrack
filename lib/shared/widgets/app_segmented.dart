import 'package:material_ui/material_ui.dart';

import 'spring_segmented_control.dart';

/// Segmented control backed by V2 [SpringSegmentedControl].
///
/// Retained as an ergonomic wrapper for tuple-based callers across forms.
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
    return SpringSegmentedControl<T>(
      items: [
        for (final (value, label) in segments)
          SpringSegmentItem<T>(value: value, label: label),
      ],
      selected: selected,
      onChanged: onChanged,
      dense: dense,
      semanticLabel: semanticLabel,
    );
  }
}
