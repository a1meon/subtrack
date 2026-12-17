import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/planned_reminder.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../home/home_controller.dart';
import '../reminder_controller.dart';

/// "接下来 14 天的提醒" (docs/design/04 §5 point 7): read-only list of
/// what the ReminderPlanner will fire, so users can trust it.
class UpcomingRemindersSection extends ConsumerWidget {
  const UpcomingRemindersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final upcoming = ref.watch(upcomingRemindersProvider);
    final views = ref.watch(homeSubscriptionsProvider).value ?? const [];
    final today = ref.watch(clockProvider).today();
    final byId = {for (final v in views) v.subscription.id: v};
    final List<Widget> rows = switch (upcoming) {
      AsyncValue(:final value?) when value.isEmpty => [
        FormRow(label: '接下来 14 天没有提醒', labelColor: t.colors.textSecondary),
      ],
      AsyncValue(:final value?) => [
        for (final r in value) _row(context, r, byId, today),
      ],
      AsyncError() => [FormRow(label: '无法计算提醒', labelColor: t.colors.dangerFg)],
      _ => [const FormRow(label: '计算中…')],
    };
    return GroupedSection(
      title: '接下来 14 天的提醒',
      bottomSpacing: false,
      children: rows,
    );
  }

  static Widget _row(
    BuildContext context,
    PlannedReminder r,
    Map<String, SubscriptionView> byId,
    LocalDate today,
  ) {
    final fire = LocalDate.fromDateTime(r.fireAt);
    final when =
        '${formatRelativeDay(fire, today)} ${formatTimeOfDay(r.fireAt.hour, r.fireAt.minute)}';
    final subs = [for (final id in r.subscriptionIds) ?byId[id]];
    final names = subs
        .map((v) => '${v.platformName} · ${v.accountLabel}')
        .join('、');
    String? offset;
    if (subs.length == 1) {
      final days = fire.daysUntil(subs.first.subscription.nextDueDate);
      offset = days == 0 ? '到期当天' : '提前 $days 天';
    } else if (r.totals.isNotEmpty) {
      offset = '共 ${r.totals.map(formatMoney).join(' + ')}';
    }
    return FormRow(
      label:
          '$when · ${names.isEmpty ? '${r.subscriptionIds.length} 个订阅' : names}',
      value: offset,
    );
  }
}
