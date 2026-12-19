import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import '../home_scope.dart';
import '../home_sections.dart';

/// Empty detail pane (docs/design/04 §6): monthly cost per platform as
/// horizontal bars, one chart per currency.
class HomeDetailOverview extends ConsumerWidget {
  const HomeDetailOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final category = ref.watch(homeCategoryProvider);
    final query = ref.watch(homeSearchProvider);
    final scope = ref.watch(homeScopeStateProvider);
    final views = (ref.watch(homeSubscriptionsProvider).value ?? const [])
        .where(
          (v) =>
              matchesQuery(v, query) &&
              (scope is! HomeScopeFilter || category.matchesView(v)) &&
              (scope != const HomeScope.filter(HomeFilter.upcoming) ||
                  isUpcoming(v)),
        )
        .toList();
    final rollups = rollupByPlatform(views);
    final currencies = sumMonthlyByCurrency(views).map((m) => m.currency);
    if (rollups.isEmpty) {
      return const Center(
        child: EmptyState(icon: Icons.bar_chart_rounded, title: '选择一个订阅查看详情'),
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: t.isDesktop ? 36 : t.space.s5,
        vertical: t.space.s6,
      ),
      child: ContentWidth(
        maxWidth: t.isDesktop ? 560 : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('每月费用 · 按平台', style: t.text.title1),
            ),
            SizedBox(height: t.space.s5),
            for (final currency in currencies) ...[
              _CurrencyChart(currency: currency, rollups: rollups),
              SizedBox(height: t.space.s4),
            ],
          ],
        ),
      ),
    );
  }
}

class _CurrencyChart extends StatelessWidget {
  const _CurrencyChart({required this.currency, required this.rollups});

  final String currency;
  final List<PlatformRollup> rollups;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final rows = [
      for (final r in rollups)
        for (final m in r.monthly)
          if (m.currency == currency) (r, m),
    ]..sort((a, b) => b.$2.priceMinor.compareTo(a.$2.priceMinor));
    final max = rows.isEmpty ? 1 : rows.first.$2.priceMinor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: t.space.s2),
          child: Text(
            '${currencyName(currency)}（$currency）',
            style: t.text.footnote.copyWith(
              color: t.colors.textTertiary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Divider(),
        SizedBox(height: t.space.s2),
        for (var i = 0; i < rows.length; i++)
          Semantics(
            label: '${rows[i].$1.platform.name}，每月 ${spokenMoney(rows[i].$2)}',
            excludeSemantics: true,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: t.space.s1 + 2),
              child: Row(
                children: [
                  PlatformAvatar(platform: rows[i].$1.platform, size: 20),
                  SizedBox(width: t.space.s2),
                  SizedBox(
                    width: 96,
                    child: Text(
                      rows[i].$1.platform.name,
                      style: t.text.body,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) => Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 6,
                          width:
                              c.maxWidth *
                              (rows[i].$2.priceMinor / max).clamp(0.02, 1),
                          decoration: BoxDecoration(
                            color: i < t.colors.chart.length
                                ? t.colors.chart[i]
                                : t.colors.chartOther,
                            borderRadius: BorderRadius.circular(t.radius.full),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: t.space.s3),
                  Text(
                    formatMoney(rows[i].$2),
                    style: t.text.body.tabular.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
