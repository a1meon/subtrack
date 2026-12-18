import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/quota_unit.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/value_objects/alert_level.dart';
import '../../../shared/format.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/subscription_price.dart';
import '../../../shared/widgets/alert_style.dart';
import '../../../shared/widgets/vpn_quota_meter.dart';
import '../../subscriptions/view/open_subscription_editor.dart';

/// Subscription summary line inside [AccountCard], supporting V2 quotas
/// (VPN 2px traffic meter, API balance, credits), `noExpiry`, and `isBundled`.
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
    final c = t.colors;
    final s = view.subscription;
    final today = ref.watch(clockProvider).today();
    final style = AlertStyle.of(view.alertLevel, c);
    final muted = view.alertLevel == AlertLevel.muted;
    final isNoExpiry = s.noExpiry;
    final relative = muted
        ? '已暂停'
        : isNoExpiry
        ? '不限时'
        : formatDaysLeftShort(view.daysLeft);
    final price = s.isBundled && (s.priceMinor == null || s.priceMinor == 0)
        ? '附赠'
        : s.price == null
        ? unknownPriceLabel
        : '${priceLabel(s)} ${formatPerCycle(s.cycle)}';
    final head = [if (s.planName.isNotEmpty) s.planName, price].join(' · ');
    final urgent =
        !isNoExpiry &&
        (view.alertLevel == AlertLevel.danger ||
            view.alertLevel == AlertLevel.warning);
    final hasVpnMeter =
        s.quotaUnit == QuotaUnit.bytes &&
        s.quotaTotal != null &&
        s.quotaTotal! > 0;
    final quotaText = !hasVpnMeter ? formatQuotaSummary(s) : null;

    return Semantics(
      label: [
        head,
        if (isNoExpiry)
          '不限时'
        else
          '下次扣费 ${formatMonthDay(s.nextDueDate, today: today)}，${muted ? '已暂停' : formatDaysLeft(view.daysLeft)}，${style.spoken}',
        ?quotaText,
      ].join('，'),
      excludeSemantics: !showEdit,
      child: Padding(
        padding: EdgeInsets.only(top: t.space.s1 + 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(head, style: t.text.body.tabular)),
                      if (s.isBundled) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: c.bgSubtle,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: c.borderHairline),
                          ),
                          child: Text(
                            s.bundledWith != null &&
                                    s.bundledWith!.trim().isNotEmpty
                                ? '随 ${s.bundledWith!.trim()} 附赠'
                                : '附赠',
                            style: t.text.caption.copyWith(
                              fontSize: 10.5,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (isNoExpiry)
                    Text(
                      muted ? '已暂停 · 不限时' : '不限时 · 按量计费',
                      style: t.text.subhead.tabular.copyWith(
                        color: c.textSecondary,
                      ),
                    )
                  else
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
                        color: c.textSecondary,
                      ),
                    ),
                  if (hasVpnMeter) ...[
                    const SizedBox(height: 6),
                    VpnQuotaMeter(
                      quotaUsed: s.quotaUsed,
                      quotaTotal: s.quotaTotal!,
                    ),
                  ] else if (quotaText != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      quotaText,
                      style: t.text.footnote.tabular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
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
