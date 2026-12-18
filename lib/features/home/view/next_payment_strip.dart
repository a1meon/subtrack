import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/value_objects/alert_level.dart';
import '../../../shared/format.dart';
import '../../../shared/subscription_price.dart';
import '../../../shared/widgets/days_badge.dart';
import '../../../shared/widgets/tactile_scale.dart';

/// Quiet V2 "下一笔扣款" footer inside [SpendSummaryCard].
///
/// Separated by a `1px border.hairline` top divider with zero coloured bar
/// or tinted banner fill. Only `<= 3 天` or overdue shows the `6px` danger dot.
class NextPaymentStrip extends StatelessWidget {
  const NextPaymentStrip({super.key, required this.view, required this.onTap});

  final SubscriptionView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final s = view.subscription;
    final when = formatDaysLeftShort(view.daysLeft);
    final label =
        '下一笔扣款：${view.platformName} · ${view.accountLabel}，'
        '${formatDaysLeft(view.daysLeft)}，${spokenPrice(s)}';
    final large = MediaQuery.textScalerOf(context).scale(10) >= 13;

    final badge = DaysBadge(
      level: view.alertLevel,
      label: view.alertLevel == AlertLevel.muted ? '已暂停' : when,
      daysLeft: view.daysLeft,
    );

    final leftText = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '下一笔扣款 · ',
            style: TextStyle(color: c.textTertiary),
          ),
          TextSpan(
            text: view.platformName,
            style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w500),
          ),
          TextSpan(
            text: ' · ${priceLabel(s)}',
            style: TextStyle(color: c.textSecondary),
          ),
        ],
      ),
      style: t.text.footnote.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      maxLines: large ? 2 : 1,
      overflow: TextOverflow.ellipsis,
    );

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: TactileScale(
        pressedScale: 0.99,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(t.radius.xs),
          hoverColor: c.bgHover,
          child: Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderHairline)),
            ),
            child: large
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [leftText, const SizedBox(height: 4), badge],
                  )
                : Row(
                    children: [
                      Expanded(child: leftText),
                      SizedBox(width: t.space.s2),
                      badge,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
