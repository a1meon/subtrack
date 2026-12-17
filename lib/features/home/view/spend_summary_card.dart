import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/value_objects/money.dart';
import '../../../shared/format.dart';
import '../home_controller.dart';
import '../home_sections.dart';
import 'next_payment_strip.dart';
import 'share_bar.dart';

/// Monthly spend card at the top of home (docs/design/02 §1).
///
/// Amounts are per currency (no FX in phase one): the currency with the
/// most subscriptions in `display`, up to 3 more in `title2` with a "+"
/// prefix, the rest folded into "+ 另 N 种货币 ›". Tapping the amount
/// toggles monthly / yearly. Wide cards (≥ 640) lay out horizontally.
class SpendSummaryCard extends ConsumerWidget {
  const SpendSummaryCard({
    super.key,
    required this.summary,
    required this.onOpenNext,
  });

  final SpendSummary summary;
  final VoidCallback onOpenNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final yearly = ref.watch(showYearlyProvider);
    final pad = t.isDesktop ? t.space.s6 : t.space.s4;
    final next = summary.next;
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= 640;
        final amounts = _Amounts(summary: summary, yearly: yearly);
        final share = summary.slices.isEmpty
            ? null
            : ShareBar(slices: summary.slices);
        final content = horizontal
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: amounts),
                  if (share != null) ...[
                    SizedBox(width: t.space.s6),
                    Expanded(
                      flex: 4,
                      child: Padding(
                        padding: EdgeInsets.only(top: t.space.s6),
                        child: share,
                      ),
                    ),
                  ],
                  if (next != null) ...[
                    SizedBox(width: t.space.s6),
                    Expanded(
                      flex: 4,
                      child: NextPaymentStrip(
                        view: next,
                        onTap: onOpenNext,
                        compact: true,
                      ),
                    ),
                  ],
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  amounts,
                  if (share != null) ...[SizedBox(height: t.space.s3), share],
                ],
              );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: t.colors.bgSurface,
            borderRadius: BorderRadius.circular(t.radius.lg),
            boxShadow: t.elevation.card,
            border: t.isDark ? Border.all(color: t.colors.borderDefault) : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(t.radius.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(padding: EdgeInsets.all(pad), child: content),
                if (next != null && !horizontal)
                  NextPaymentStrip(view: next, onTap: onOpenNext),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Amounts extends ConsumerWidget {
  const _Amounts({required this.summary, required this.yearly});

  final SpendSummary summary;
  final bool yearly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final secondary = t.text.footnote.copyWith(color: t.colors.textSecondary);
    Money scale(Money m) =>
        yearly ? m.copyWith(priceMinor: m.priceMinor * 12) : m;
    final primary = summary.primary;
    final others = summary.others.map(scale).toList();
    final shown = others.length > 3 ? others.take(2).toList() : others;
    final hidden = others.length - shown.length;
    final spoken = [
      '${yearly ? '全年' : '本月'}预计支出',
      if (primary != null) spokenMoney(scale(primary)) else '0',
      for (final m in others) '另加 ${spokenMoney(m)}',
      '${summary.activeCount} 项订阅',
    ].join('，');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(yearly ? '全年预计支出' : '本月预计支出', style: secondary),
            ),
            Text('${summary.activeCount} 项订阅', style: secondary),
          ],
        ),
        SizedBox(height: t.space.s1),
        Semantics(
          button: true,
          label: spoken,
          hint: yearly ? '切换为按月显示' : '切换为按年显示',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(t.radius.sm),
            onTap: () => ref.read(showYearlyProvider.notifier).toggle(),
            child: AnimatedSwitcher(
              duration: t.motion.base,
              child: Column(
                key: ValueKey(yearly),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PrimaryAmount(
                    money: primary == null ? null : scale(primary),
                  ),
                  for (final m in shown)
                    Text(
                      '+ ${formatMoney(m)}',
                      style: t.text.title2.tabular.copyWith(
                        color: t.colors.textSecondary,
                      ),
                    ),
                  if (hidden > 0)
                    Text(
                      '+ 另 $hidden 种货币 ›',
                      style: t.text.subhead.copyWith(color: t.colors.accent),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (others.isNotEmpty || primary != null) ...[
          SizedBox(height: t.space.s1),
          Text(
            yearly ? '按年折算 · 按币种分别汇总' : '按币种分别汇总，不做汇率换算',
            style: t.text.subhead.copyWith(color: t.colors.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _PrimaryAmount extends StatelessWidget {
  const _PrimaryAmount({required this.money});

  final Money? money;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final m = money;
    final display = t.text.display.tabular;
    if (m == null) {
      return Text('—', style: display.copyWith(color: t.colors.textTertiary));
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: currencySymbol(m.currency),
            style: t.text.title2.copyWith(fontWeight: FontWeight.w600),
          ),
          const TextSpan(text: ' '),
          TextSpan(text: formatAmount(m)),
        ],
      ),
      style: display,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.fade,
    );
  }
}
