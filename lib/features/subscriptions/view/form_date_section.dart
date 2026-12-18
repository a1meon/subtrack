import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/app_segmented.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/spring_expander.dart';
import '../subscription_form_model.dart';
import 'due_preview_card.dart';

/// 日期 group (docs/design/04 §3 + V2): optional `noExpiry` toggle, start date
/// *or* due date, auto-renew, and the live due-date preview.
class FormDateSection extends ConsumerWidget {
  const FormDateSection({
    super.key,
    required this.model,
    required this.onChanged,
  });

  final SubscriptionFormModel model;
  final VoidCallback onChanged;

  Future<void> _pick(BuildContext context, LocalDate today) async {
    final m = model;
    final current = m.dateMode == DateMode.start ? m.startDate : m.dueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current.toLocalDateTime(),
      firstDate: DateTime(today.year - 20),
      lastDate: DateTime(today.year + 20),
      helpText: m.dateMode == DateMode.start ? '开始日期' : '下次到期日',
      cancelText: '取消',
      confirmText: '确定',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked == null || !context.mounted) return;
    final d = LocalDate.fromDateTime(picked);
    if (m.dateMode == DateMode.start) {
      m.startDate = d;
    } else {
      m.dueDate = d;
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final today = ref.watch(clockProvider).today();
    final m = model;
    final date = m.dateMode == DateMode.start ? m.startDate : m.dueDate;
    final preview = m.preview(today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupedSection(
          title: '日期',
          bottomSpacing: false,
          children: [
            FormRow(
              label: '不限时（无固定到期日）',
              trailing: Switch.adaptive(
                key: const ValueKey('form_no_expiry_switch'),
                value: m.noExpiry,
                onChanged: (v) {
                  m.noExpiry = v;
                  m.autoRenew = !v;
                  onChanged();
                },
              ),
            ),
            if (!m.noExpiry) ...[
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: t.space.s4,
                  vertical: t.space.s2,
                ),
                child: AppSegmented<DateMode>(
                  semanticLabel: '日期类型',
                  segments: const [
                    (DateMode.start, '我知道开始日期'),
                    (DateMode.due, '我知道到期日'),
                  ],
                  selected: m.dateMode,
                  onChanged: (v) {
                    m.dateMode = v;
                    onChanged();
                  },
                ),
              ),
              FormRow(
                label: m.dateMode == DateMode.start ? '开始日期' : '下次到期日',
                trailing: Text(
                  formatFullDate(date),
                  style: t.text.body.copyWith(color: t.colors.accent),
                ),
                semanticLabel:
                    '${m.dateMode == DateMode.start ? '开始日期' : '下次到期日'}，'
                    '${formatFullDate(date)}，点按修改',
                onTap: () => _pick(context, today),
              ),
              FormRow(
                label: '自动续费',
                trailing: Switch.adaptive(
                  value: m.autoRenew,
                  onChanged: (v) {
                    m.autoRenew = v;
                    onChanged();
                  },
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(t.space.s1, t.space.s2, t.space.s1, 0),
          child: Text(
            m.noExpiry
                ? '适用于按量流量包或预付费 API 余额，首页将显示「不限时」，不触发到期告警。'
                : (m.autoRenew
                      ? '到期后按周期自动往后推算。'
                      : '关闭后到期不再往后推算，变为「已过期」。到期前照常提醒。'),
            style: t.text.footnote.copyWith(color: t.colors.textSecondary),
          ),
        ),
        SpringExpander(
          expanded: !m.noExpiry,
          child: Padding(
            padding: EdgeInsets.only(top: t.space.s3),
            child: DuePreviewCard(
              preview: preview,
              today: today,
              onUseSuggested: () {
                m.useSuggested(today);
                onChanged();
              },
            ),
          ),
        ),
        SizedBox(height: t.space.s5),
      ],
    );
  }
}
