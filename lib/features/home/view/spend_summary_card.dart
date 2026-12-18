import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/value_objects/money.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/rolling_money_text.dart';
import '../../../shared/widgets/spring_segmented_control.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import '../home_sections.dart';
import 'next_payment_strip.dart';

/// Minimalist V2 spend summary card (Obsidian Dark Pro / Porcelain Light).
///
/// - Zero `ShareBar` rainbow clutter.
/// - Top quiet title (`本月预计支出` / `全年预计支出` + optional category suffix)
///   paired with a compact spring `月度 | 年度` segmented switch.
/// - Tappable middle amount zone featuring [RollingMoneyText] per-digit
///   odometer transitions for primary and secondary currencies.
/// - Bottom `1px border.hairline` quiet next-payment preview row.
class SpendSummaryCard extends ConsumerWidget {
  const SpendSummaryCard({
    super.key,
    required this.summary,
    required this.onOpenNext,
    this.category = UiCategoryFilter.all,
  });

  final SpendSummary summary;
  final VoidCallback onOpenNext;
  final UiCategoryFilter category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final c = t.colors;
    final yearly = ref.watch(showYearlyProvider);
    final reduced = AppMotionV2.isReduced(context);
    final pad = t.isDesktop ? t.space.s6 : t.space.s5;
    final next = summary.next;
    final r = BorderRadius.circular(t.radius.lg);

    Money scale(Money m) =>
        yearly ? m.copyWith(priceMinor: m.priceMinor * 12) : m;

    final primary = summary.primary == null ? null : scale(summary.primary!);
    final others = summary.others.map(scale).toList();
    final shown = others.length > 3 ? others.take(2).toList() : others;
    final hidden = others.length - shown.length;

    final titleBase = yearly ? '全年预计支出' : '本月预计支出';
    final titleText = category == UiCategoryFilter.all
        ? titleBase
        : '$titleBase · ${category.label}';

    final spoken = [
      titleText,
      if (primary != null) spokenMoney(primary) else '0',
      for (final m in others) '另加 ${spokenMoney(m)}',
      '${summary.activeCount} 项有效',
    ].join('，');

    final symbolSize = t.isDesktop ? 18.0 : 20.0;
    final symbolStyle = t.text.title2.tabular.copyWith(
      fontSize: symbolSize,
      fontWeight: FontWeight.w500,
      color: c.textSecondary,
    );

    final amountBlock = Semantics(
      button: true,
      label: spoken,
      hint: yearly ? '切换为按月显示' : '切换为按年显示',
      excludeSemantics: true,
      child: TactileScale(
        pressedScale: 0.985,
        child: InkWell(
          borderRadius: BorderRadius.circular(t.radius.sm),
          hoverColor: c.bgHover,
          onTap: () => ref.read(showYearlyProvider.notifier).toggle(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (primary == null)
                  Text(
                    '—',
                    style: t.text.display.tabular.copyWith(
                      color: c.textTertiary,
                    ),
                  )
                else
                  RollingMoneyText(
                    amountText: formatAmount(primary),
                    numericValue: primary.priceMinor.toDouble(),
                    symbol: currencySymbol(primary.currency),
                    symbolGap: true,
                    style: t.text.display.tabular,
                    symbolStyle: symbolStyle,
                  ),
                if (shown.isNotEmpty || hidden > 0) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final m in shown)
                        RollingMoneyText(
                          prefix: '+ ',
                          symbol: currencySymbol(m.currency),
                          amountText: formatAmount(m),
                          numericValue: m.priceMinor.toDouble(),
                          style: t.text.title2.tabular.copyWith(
                            fontSize: t.isDesktop ? 15 : 16,
                            fontWeight: FontWeight.w500,
                            color: c.textSecondary,
                          ),
                        ),
                      if (hidden > 0)
                        Text(
                          '+ 另 $hidden 种货币 ›',
                          style: t.text.footnote.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final headerTitle = AnimatedSwitcher(
      duration: reduced
          ? AppMotionV2.reduced
          : const Duration(milliseconds: 200),
      switchInCurve: AppMotionV2.decel,
      switchOutCurve: AppMotionV2.exit,
      transitionBuilder: (child, animation) {
        if (reduced) {
          return FadeTransition(opacity: animation, child: child);
        }
        final dy = yearly ? 6.0 : -6.0;
        return FadeTransition(
          opacity: animation,
          child: AnimatedBuilder(
            animation: animation,
            child: child,
            builder: (context, cWidget) => Transform.translate(
              offset: Offset(0, (1.0 - animation.value) * dy),
              child: cWidget,
            ),
          ),
        );
      },
      child: Align(
        key: ValueKey(titleText),
        alignment: Alignment.centerLeft,
        child: Text(
          titleText,
          style: t.text.footnote.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: c.textSecondary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );

    final periodSwitch = SpringSegmentedControl<bool>(
      dense: true,
      semanticLabel: '统计周期',
      items: const [
        SpringSegmentItem<bool>(value: false, label: '月度'),
        SpringSegmentItem<bool>(value: true, label: '年度'),
      ],
      selected: yearly,
      onChanged: (nextYearly) {
        if (nextYearly != yearly) {
          ref.read(showYearlyProvider.notifier).toggle();
        }
      },
    );

    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: r,
        border: Border.all(color: c.borderHairline),
        boxShadow: t.elevation.card,
        gradient: t.isDark
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF151519), Color(0xFF111114)],
              )
            : null,
      ),
      foregroundDecoration: t.isDark
          ? BoxDecoration(
              borderRadius: r,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.borderSpecular, const Color(0x00FFFFFF)],
                stops: const [0.0, 0.05],
              ),
            )
          : null,
      child: ClipRRect(
        borderRadius: r,
        child: Padding(
          padding: EdgeInsets.fromLTRB(pad, pad, pad, pad - 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: headerTitle),
                  SizedBox(width: t.space.s2),
                  periodSwitch,
                ],
              ),
              const SizedBox(height: 10),
              amountBlock,
              const SizedBox(height: 6),
              Text(
                yearly
                    ? '${summary.activeCount} 项有效 · 按年折算 · 按币种汇总'
                    : '${summary.activeCount} 项有效 · 按币种汇总',
                style: t.text.footnote.tabular.copyWith(color: c.textTertiary),
              ),
              if (next != null)
                NextPaymentStrip(view: next, onTap: onOpenNext),
            ],
          ),
        ),
      ),
    );
  }
}
