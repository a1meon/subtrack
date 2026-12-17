import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../home_controller.dart';
import '../home_sections.dart';

/// Empty detail pane (docs/design/04 §6): monthly cost per platform as
/// horizontal bars, one chart per currency.
class HomeDetailOverview extends ConsumerWidget {
  const HomeDetailOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final views = ref.watch(homeSubscriptionsProvider).value ?? const [];
    final rollups = rollupByPlatform(views);
    final currencies = sumMonthlyByCurrency(views).map((m) => m.currency);
    if (rollups.isEmpty) {
      return const Center(
        child: EmptyState(icon: Icons.bar_chart_rounded, title: '选择一个订阅查看详情'),
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.all(t.space.s6),
      child: ContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('每月费用 · 按平台', style: t.text.title1),
            ),
            SizedBox(height: t.space.s1),
            Text(
              '按币种分别统计，不做汇率换算。选择左侧的订阅查看平台和账号详情。',
              style: t.text.callout.copyWith(color: t.colors.textSecondary),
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
    return AppCard(
      padding: EdgeInsets.all(t.space.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${currencyName(currency)}（$currency）', style: t.text.headline),
          SizedBox(height: t.space.s3),
          for (var i = 0; i < rows.length; i++)
            Semantics(
              label:
                  '${rows[i].$1.platform.name}，每月 ${spokenMoney(rows[i].$2)}',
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
                            height: 8,
                            width:
                                c.maxWidth *
                                (rows[i].$2.priceMinor / max).clamp(0.02, 1),
                            decoration: BoxDecoration(
                              color: i < t.colors.chart.length
                                  ? t.colors.chart[i]
                                  : t.colors.chartOther,
                              borderRadius: BorderRadius.circular(
                                t.radius.full,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: t.space.s3),
                    Text(
                      formatMoney(rows[i].$2),
                      style: t.text.body.tabular.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
