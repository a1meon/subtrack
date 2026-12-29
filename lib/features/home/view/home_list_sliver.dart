import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/env.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/services/cost_summary.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/spring_segmented_control.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import '../home_scope.dart';
import '../home_sections.dart';
import 'home_banners.dart';
import 'home_groups.dart';
import 'spend_summary_card.dart';

/// Callbacks shared by the phone and Mac home layouts.
class HomeActions {
  const HomeActions({
    required this.openSubscription,
    required this.editSubscription,
    required this.openPlatform,
    required this.addSubscription,
    this.openNext,
  });

  final void Function(SubscriptionView view) openSubscription;
  final void Function(SubscriptionView view) editSubscription;
  final void Function(String platformId) openPlatform;
  final VoidCallback addSubscription;

  /// Optional override when tapping the summary card's next-payment footer.
  final void Function(SubscriptionView view)? openNext;
}

/// Home content as a sliver: banners, summary card, category rail,
/// staggered groups and footer, plus loading / empty / error states.
class HomeListSliver extends ConsumerWidget {
  const HomeListSliver({
    super.key,
    required this.actions,
    this.showFilter = true,
    this.showSummary = true,
  });

  final HomeActions actions;
  final bool showFilter;
  final bool showSummary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final subscriptions = ref.watch(homeSubscriptionsProvider);
    final scope = ref.watch(homeScopeStateProvider);
    final category = ref.watch(homeCategoryProvider);
    final query = ref.watch(homeSearchProvider);

    final List<Widget> children;
    switch (subscriptions) {
      case AsyncError() when !subscriptions.hasValue:
        children = [
          EmptyState(
            icon: Icons.cloud_off_rounded,
            iconColor: t.colors.dangerFg,
            title: '加载失败',
            message: '读取本机数据时出错，请重试。',
            action: AppButton.primary(
              label: '重试',
              onPressed: () => ref.invalidate(homeSubscriptionsProvider),
            ),
          ),
        ];
      case AsyncValue(:final value?):
        children = _content(context, ref, value, scope, category, query);
      default:
        children = [SkeletonList(showSummary: showSummary)];
    }
    if (AppEnv.standalone && subscriptions.value?.isEmpty == true) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Column(
          children: [
            children.first,
            Expanded(
              child: Align(
                alignment: const Alignment(0, -.18),
                child: children.last,
              ),
            ),
          ],
        ),
      );
    }
    return SliverList.list(children: children);
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    List<SubscriptionView> all,
    HomeScope scope,
    UiCategoryFilter category,
    String query,
  ) {
    final t = context.tokens;
    if (all.isEmpty) {
      return [
        const HomeBanners(views: []),
        EmptyState(
          icon: Icons.event_note_outlined,
          title: '暂无订阅',
          action: AppButton.primary(
            label: '添加订阅',
            large: true,
            icon: Icons.add_rounded,
            onPressed: actions.addSubscription,
          ),
        ),
      ];
    }

    final filter = scope is HomeScopeFilter ? scope.filter : null;
    final activeCategory = filter != null ? category : UiCategoryFilter.all;
    final views = all
        .where(
          (v) =>
              matchesQuery(v, query) &&
              (filter != HomeFilter.upcoming || isUpcoming(v)),
        )
        .toList();

    final summaryViews = views.where(activeCategory.matchesView).toList();
    final summaryTotals = ref.watch(showYearlyProvider)
        ? summarizeYearly(summaryViews.map((v) => v.subscription))
        : summaryViews.length == all.length
        ? (ref.watch(homeMonthlyTotalsProvider).value ??
              summarizeMonthly(all.map((v) => v.subscription)))
        : summarizeMonthly(summaryViews.map((v) => v.subscription));
    final summary = buildSpendSummary(summaryTotals, summaryViews);

    int countFor(UiCategoryFilter cat) => cat == UiCategoryFilter.all
        ? views.length
        : views.where(cat.matchesView).length;

    return [
      HomeBanners(views: all, onOpenPlatform: actions.openPlatform),
      if (showSummary) ...[
        SpendSummaryCard(
          summary: summary,
          category: activeCategory,
          onOpenNext: () {
            final next = summary.next;
            if (next == null) return;
            if (actions.openNext != null) {
              actions.openNext!(next);
            } else {
              actions.openSubscription(next);
            }
          },
        ),
        SizedBox(height: t.space.s4),
      ],
      if (showFilter && filter != null) ...[
        SlidingCategoryBar<UiCategoryFilter>(
          semanticLabel: '分类筛选',
          items: [
            for (final cat in UiCategoryFilter.values)
              SpringSegmentItem<UiCategoryFilter>(
                value: cat,
                label: cat.label,
                count: countFor(cat),
              ),
          ],
          selected: category,
          onChanged: (nextCategory) {
            ref.read(homeCategoryProvider.notifier).set(nextCategory);
            ref.read(expandedSubscriptionProvider.notifier).expand(null);
            ref.read(selectedSubscriptionProvider.notifier).select(null);
          },
        ),
        SizedBox(height: t.space.s4),
      ],
      HomeGroups(
        views: views,
        scope: scope,
        category: activeCategory,
        query: query,
        actions: actions,
      ),
    ];
  }
}
