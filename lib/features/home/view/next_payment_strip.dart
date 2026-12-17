import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../shared/format.dart';
import '../../../shared/subscription_price.dart';
import '../../../shared/widgets/alert_style.dart';

/// "下一笔" strip at the bottom of the summary card (02 §1): 3px bar and
/// icon in the subscription's alert colour; tap opens it.
class NextPaymentStrip extends ConsumerWidget {
  const NextPaymentStrip({
    super.key,
    required this.view,
    required this.onTap,
    this.compact = false,
  });

  final SubscriptionView view;
  final VoidCallback onTap;

  /// Stacked layout for the right column of the horizontal card.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final style = AlertStyle.of(view.alertLevel, t.colors);
    final today = ref.watch(clockProvider).today();
    final s = view.subscription;
    final when = formatDaysLeftShort(view.daysLeft);
    final name = '${view.platformName} · ${view.accountLabel}';
    final base = t.text.subhead;
    final whenText = TextSpan(
      children: [
        TextSpan(
          text: when,
          style: TextStyle(color: style.fg, fontWeight: FontWeight.w600),
        ),
        TextSpan(text: ' · ${priceLabel(s)}'),
      ],
    );
    final label =
        '下一笔：$name，${formatDaysLeft(view.daysLeft)}，${spokenPrice(s)}';
    final icon = Icon(style.icon, size: 16, color: style.fg);
    final Widget content;
    if (compact) {
      content = Container(
        padding: EdgeInsets.all(t.space.s3),
        decoration: BoxDecoration(
          color: t.colors.bgSubtle,
          borderRadius: BorderRadius.circular(t.radius.sm),
          border: Border(left: BorderSide(color: style.solid, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                icon,
                SizedBox(width: t.space.s1),
                Text(
                  '下一笔',
                  style: t.text.footnote.copyWith(
                    color: t.colors.textSecondary,
                  ),
                ),
              ],
            ),
            SizedBox(height: t.space.s1),
            Text(
              name,
              style: t.text.headline,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text.rich(whenText, style: base.tabular),
            Text(
              formatMonthDay(s.nextDueDate, today: today),
              style: t.text.footnote.copyWith(color: t.colors.textTertiary),
            ),
          ],
        ),
      );
    } else {
      content = Container(
        padding: EdgeInsets.symmetric(
          horizontal: t.space.s4 - 3,
          vertical: t.space.s3,
        ),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: t.colors.borderDefault),
            left: BorderSide(color: style.solid, width: 3),
          ),
        ),
        child: Row(
          children: [
            icon,
            SizedBox(width: t.space.s2),
            Expanded(
              child: MediaQuery.textScalerOf(context).scale(10) >= 13
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('下一笔：$name', style: base),
                        Text.rich(whenText, style: base.tabular),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Text(
                            '下一笔：$name',
                            style: base,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: t.space.s2),
                        Text.rich(whenText, style: base.tabular),
                      ],
                    ),
            ),
          ],
        ),
      );
    }
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}
