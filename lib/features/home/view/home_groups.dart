import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../home_controller.dart';
import '../home_scope.dart';
import '../home_sections.dart';
import 'home_list_sliver.dart';
import 'platform_rollup_row.dart';
import 'subscription_row.dart';

/// Grouped list for the current [scope] (docs/design/04 §1 point 5–6).
class HomeGroups extends ConsumerWidget {
  const HomeGroups({
    super.key,
    required this.views,
    required this.scope,
    required this.actions,
  });

  final List<SubscriptionView> views;
  final HomeScope scope;
  final HomeActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final selectedId = ref.watch(selectedSubscriptionProvider);
    final (shown, emptyText) = switch (scope) {
      HomeScopeFilter(filter: HomeFilter.upcoming) => (
        views.where(isUpcoming).toList(),
        '最近 7 天没有要到期的订阅',
      ),
      HomeScopePaused() => (views.where(isPaused).toList(), '没有已暂停的订阅'),
      HomeScopePlatform(:final platformId) => (
        views.where((v) => v.platform.id == platformId).toList(),
        '这个平台还没有订阅',
      ),
      _ => (views, '没有匹配的订阅'),
    };
    if (shown.isEmpty) {
      return EmptyState(
        icon: Icons.check_circle_outline_rounded,
        title: emptyText,
      );
    }
    if (scope case HomeScopeFilter(filter: HomeFilter.byPlatform)) {
      final rollups = rollupByPlatform(shown);
      return AppCard(
        child: Column(
          children: [
            for (var i = 0; i < rollups.length; i++) ...[
              if (i > 0) _inset(context),
              PlatformRollupRow(
                rollup: rollups[i],
                onTap: () => actions.openPlatform(rollups[i].platform.id),
              ),
            ],
          ],
        ),
      );
    }
    final groups = groupHomeViews(shown);
    final pausedOpen =
        ref.watch(pausedExpandedProvider) || scope is HomeScopePaused;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final g in groups)
          _Group(
            group: g,
            collapsed: g.kind == HomeGroupKind.paused && !pausedOpen,
            onToggle:
                g.kind == HomeGroupKind.paused && scope is! HomeScopePaused
                ? () => ref.read(pausedExpandedProvider.notifier).toggle()
                : null,
            selectedId: selectedId,
            actions: actions,
          ),
        _Footer(views: shown),
        SizedBox(height: t.space.s8),
      ],
    );
  }

  static Widget _inset(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.only(left: t.isDesktop ? 55 : 68),
      child: const Divider(),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.group,
    required this.collapsed,
    required this.onToggle,
    required this.selectedId,
    required this.actions,
  });

  final HomeGroup group;
  final bool collapsed;
  final VoidCallback? onToggle;
  final String? selectedId;
  final HomeActions actions;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final urgent =
        group.kind == HomeGroupKind.overdue ||
        group.kind == HomeGroupKind.within7;
    final style = t.text.footnote.copyWith(
      color: urgent ? t.colors.dangerFg : t.colors.textSecondary,
      fontWeight: urgent ? FontWeight.w600 : FontWeight.w400,
    );
    final header = Padding(
      padding: EdgeInsets.fromLTRB(t.space.s1, 0, t.space.s1, t.space.s2),
      child: Row(
        children: [
          Expanded(child: Text(group.kind.title, style: style)),
          Text('${group.views.length}', style: style),
          if (onToggle != null)
            Icon(
              collapsed
                  ? Icons.chevron_right_rounded
                  : Icons.expand_more_rounded,
              size: 16,
              color: style.color,
            ),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: t.space.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            label: '${group.kind.title}，${group.views.length} 项',
            expanded: onToggle == null ? null : !collapsed,
            button: onToggle != null,
            excludeSemantics: true,
            child: onToggle == null
                ? header
                : InkWell(onTap: onToggle, child: header),
          ),
          AnimatedSize(
            duration: t.motion.base,
            alignment: Alignment.topCenter,
            child: collapsed
                ? const SizedBox(width: double.infinity)
                : AppCard(
                    child: Column(
                      children: [
                        for (var i = 0; i < group.views.length; i++) ...[
                          if (i > 0) HomeGroups._inset(context),
                          SubscriptionRow(
                            key: ValueKey(group.views[i].subscription.id),
                            view: group.views[i],
                            selected:
                                group.views[i].subscription.id == selectedId,
                            onOpen: () =>
                                actions.openSubscription(group.views[i]),
                            onEdit: () =>
                                actions.editSubscription(group.views[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// "共 6 项 · 年度合计 ¥626 + $1,296" (per currency).
class _Footer extends StatelessWidget {
  const _Footer({required this.views});

  final List<SubscriptionView> views;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final yearly = sumMonthlyByCurrency(views)
        .map(
          (m) => formatMoney(
            m.copyWith(priceMinor: m.priceMinor * 12),
            wholeUnits: true,
          ),
        )
        .join(' + ');
    return Text(
      [
        '共 ${views.length} 项',
        if (yearly.isNotEmpty) '年度合计 $yearly',
      ].join(' · '),
      textAlign: TextAlign.center,
      style: t.text.footnote.copyWith(color: t.colors.textTertiary),
    );
  }
}
