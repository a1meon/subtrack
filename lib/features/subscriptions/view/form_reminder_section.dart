import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/grouped_section.dart';
import '../subscription_form_model.dart';

/// 提醒 group: use the device-wide settings, or this subscription's own
/// "提前 3 天 / 1 天 / 当天" (docs/design/04 §3).
class FormReminderSection extends StatelessWidget {
  const FormReminderSection({
    super.key,
    required this.model,
    required this.onChanged,
  });

  final SubscriptionFormModel model;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final m = model;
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
    return GroupedSection(
      title: '提醒',
      footer: m.useGlobalReminders
          ? '按「设置 › 提醒」里的时间点提醒。'
          : (m.offsets.isEmpty ? '没有选择任何时间点，这个订阅不会提醒。' : null),
      children: [
        FormRow(
          label: '使用全局提醒设置',
          trailing: Switch.adaptive(
            value: m.useGlobalReminders,
            onChanged: (v) {
              m.useGlobalReminders = v;
              onChanged();
            },
          ),
        ),
        if (!m.useGlobalReminders) ...[
          offset(3, '提前 3 天'),
          offset(1, '提前 1 天'),
          offset(0, '到期当天'),
        ],
      ],
    );
  }
}
