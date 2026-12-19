import 'package:material_ui/material_ui.dart';

import '../../domain/entities/platform_category.dart';
import '../platform_categories.dart';
import 'grouped_section.dart';

/// Single-choice category field for platforms and individual subscriptions.
class CategoryField extends StatelessWidget {
  const CategoryField({
    super.key,
    required this.category,
    required this.onChanged,
    this.label = '分类',
  });

  final PlatformCategory category;
  final ValueChanged<PlatformCategory> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => PopupMenuButton<PlatformCategory>(
    tooltip: '选择分类',
    initialValue: category,
    onSelected: onChanged,
    itemBuilder: (_) => [
      for (final cat in PlatformCategory.values)
        PopupMenuItem(height: 44, value: cat, child: Text(cat.label)),
    ],
    child: IgnorePointer(
      child: FormRow(
        label: label,
        value: category.label,
        showChevron: true,
        onTap: () {},
      ),
    ),
  );
}
