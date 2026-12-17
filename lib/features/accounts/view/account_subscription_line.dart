import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/value_objects/alert_level.dart';
import '../../../shared/format.dart';
import '../../../shared/subscription_price.dart';
import '../../../shared/widgets/alert_style.dart';
import '../../subscriptions/view/open_subscription_editor.dart';

/// "Plus · $20.00 / 月" + "下次扣费 1月3日 · 3 天后" inside an account card;
/// the relative part uses the alert colour. With several subscriptions on
/// one account each line gets its own edit button.
class AccountSubscriptionLine extends ConsumerWidget {
  const AccountSubscriptionLine({
    super.key,
    required this.view,
    this.showEdit = false,
  });

  final SubscriptionView view;
  final bool showEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final s = view.subscription;
    final today = ref.watch(clockProvider).today();
    final style = AlertStyle.of(view.alertLevel, t.colors);
    final muted = view.alertLevel == AlertLevel.muted;
    final relative = muted ? '已暂停' : formatDaysLeftShort(view.daysLeft);
    final price = s.price == null
        ? unknownPriceLabel
        : '${priceLabel(s)} ${formatPerCycle(s.cycle)}';
    final head = [if (s.planName.isNotEmpty) s.planName, price].join(' · ');
    final urgent =
        view.alertLevel == AlertLevel.danger ||
        view.alertLevel == AlertLevel.warning;
    return Semantics(
      label:
          '$head，下次扣费 ${formatMonthDay(s.nextDueDate, today: today)}，'
          '${muted ? '已暂停' : formatDaysLeft(view.daysLeft)}，${style.spoken}',
      excludeSemantics: !showEdit,
      child: Padding(
        padding: EdgeInsets.only(top: t.space.s1 + 2),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(head, style: t.text.body.tabular),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text:
                              '下次扣费 ${formatMonthDay(s.nextDueDate, today: today)} · ',
                        ),
                        TextSpan(
                          text: relative,
                          style: TextStyle(
                            color: urgent ? style.fg : null,
                            fontWeight: urgent ? FontWeight.w600 : null,
                          ),
                        ),
                        if (!s.autoRenew) const TextSpan(text: ' · 未开自动续费'),
                      ],
                    ),
                    style: t.text.subhead.tabular.copyWith(
                      color: t.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (showEdit)
              IconButton(
                tooltip: '编辑 ${s.planName}',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () =>
                    openSubscriptionEditor(context, subscriptionId: s.id),
              ),
          ],
        ),
      ),
    );
  }
}
