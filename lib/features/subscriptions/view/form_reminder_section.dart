import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/spring_expander.dart';
import '../../settings/reminder_controller.dart';
import '../../settings/view/settings_page.dart';
import '../subscription_form_model.dart';

/// Compact reminder row + expandable custom offsets (V2.1):
/// single line showing `跟随全局 · 3天、1天前` (or custom summary) with toggle
/// to reveal `提前 3 天 / 1 天 / 当天`.
class FormReminderSection extends ConsumerWidget {
  const FormReminderSection({
    super.key,
    required this.model,
    required this.onChanged,
  });

  final SubscriptionFormModel model;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = model;
    final global = ref.watch(reminderSettingsProvider).value;
    final globalSummary = global == null
        ? '跟随全局'
        : '跟随全局 · ${formatReminderSummary(global).split(' · ').first}';

    Widget offset(int days, String label) => FormRow(
      label: label,
      trailing: Switch.adaptive(
        value: m.offsets.contains(days),
        onChanged: (v) {
          v ? m.offsets.add(days) : m.offsets.remove(days);
          onChanged();
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormRow(
          label: '提醒',
          value: m.useGlobalReminders ? globalSummary : '自定义',
          trailing: Switch.adaptive(
            value: m.useGlobalReminders,
            onChanged: (v) {
              m.useGlobalReminders = v;
              onChanged();
            },
          ),
        ),
        SpringExpander(
          expanded: !m.useGlobalReminders,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(),
              offset(3, '提前 3 天'),
              const Divider(),
              offset(1, '提前 1 天'),
              const Divider(),
              offset(0, '到期当天'),
            ],
          ),
        ),
      ],
    );
  }
}
