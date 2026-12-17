import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_segmented.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/skeleton.dart';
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
  });

  final void Function(SubscriptionView view) openSubscription;
  final void Function(SubscriptionView view) editSubscription;
  final void Function(String platformId) openPlatform;
  final VoidCallback addSubscription;
}

/// Home content as a sliver: banners, summary card, filter, groups and
/// footer, plus loading / empty / error states (docs/design/04 §1).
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
        children = _content(context, ref, value, scope, query);
      default:
        children = [SkeletonList(showSummary: showSummary)];
    }
    return SliverList.list(children: children);
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    List<SubscriptionView> all,
    HomeScope scope,
    String query,
  ) {
    final t = context.tokens;
    if (all.isEmpty) {
      return [
        const HomeBanners(views: []),
        EmptyState(
          icon: Icons.event_note_outlined,
          title: '还没有订阅',
          message: '添加第一个订阅，到期前我们会提醒你。',
          action: AppButton.primary(
            label: '添加订阅',
            icon: Icons.add_rounded,
            onPressed: actions.addSubscription,
          ),
          secondary: AppButton(
            label: '连接 ChatGPT / Claude / RunningHub 自动读取',
            variant: AppButtonVariant.text,
            onPressed: actions.addSubscription,
          ),
        ),
      ];
    }
    final views = all.where((v) => matchesQuery(v, query)).toList();
    final summary = buildSpendSummary(
      ref.watch(homeMonthlyTotalsProvider).value ?? const [],
      all,
    );
    final filter = scope is HomeScopeFilter ? scope.filter : null;
    return [
      HomeBanners(views: all, onOpenPlatform: actions.openPlatform),
      if (showSummary) ...[
        SpendSummaryCard(
          summary: summary,
          onOpenNext: () {
            final next = summary.next;
            if (next != null) actions.openSubscription(next);
          },
        ),
        SizedBox(height: t.space.s4),
      ],
      if (showFilter && filter != null) ...[
        AppSegmented<HomeFilter>(
          semanticLabel: '筛选',
          segments: const [
            (HomeFilter.all, '全部'),
            (HomeFilter.upcoming, '即将到期'),
            (HomeFilter.byPlatform, '按平台'),
          ],
          selected: filter,
          onChanged: (f) => ref
              .read(homeScopeStateProvider.notifier)
              .set(HomeScope.filter(f)),
        ),
        SizedBox(height: t.space.s4),
      ],
      HomeGroups(views: views, scope: scope, actions: actions),
    ];
  }
}
