import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/staggered_entrance.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import '../home_scope.dart';
import '../home_sections.dart';
import 'home_list_sliver.dart';
import 'platform_rollup_row.dart';
import 'subscription_row.dart';

/// Grouped list for the current [scope] and [category] with staggered
/// generation-gated entrance animations.
class HomeGroups extends ConsumerStatefulWidget {
  const HomeGroups({
    super.key,
    required this.views,
    required this.scope,
    required this.actions,
    this.category = UiCategoryFilter.all,
    this.query = '',
  });

  final List<SubscriptionView> views;
  final HomeScope scope;
  final HomeActions actions;
  final UiCategoryFilter category;
  final String query;

  @override
  ConsumerState<HomeGroups> createState() => _HomeGroupsState();
}

class _HomeGroupsState extends ConsumerState<HomeGroups> {
  final StaggeredRegistry _registry = StaggeredRegistry();
  int _generationId = 0;

  @override
  void didUpdateWidget(covariant HomeGroups oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope ||
        oldWidget.category != widget.category ||
        oldWidget.query != widget.query) {
      _generationId++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final selectedId = ref.watch(selectedSubscriptionProvider);
    final expandedId = ref.watch(expandedSubscriptionProvider);

    final categoryFiltered =
        widget.scope is HomeScopeFilter &&
            widget.category != UiCategoryFilter.all
        ? widget.views.where(widget.category.matchesView).toList()
        : widget.views;

    final (shown, emptyText, isCategoryEmpty) = switch (widget.scope) {
      HomeScopeFilter(filter: HomeFilter.upcoming) => (
        categoryFiltered.where(isUpcoming).toList(),
        '最近 7 天没有要到期的订阅',
        false,
      ),
      HomeScopePaused() => (
        widget.views.where(isPaused).toList(),
        '没有已暂停的订阅',
        false,
      ),
      HomeScopePlatform(:final platformId) => (
        widget.views.where((v) => v.platform.id == platformId).toList(),
        '这个平台还没有订阅',
        false,
      ),
      _ => (
        categoryFiltered,
        widget.category != UiCategoryFilter.all ? '当前分类暂无订阅' : '没有匹配的订阅',
        widget.category != UiCategoryFilter.all && widget.query.trim().isEmpty,
      ),
    };

    if (shown.isEmpty) {
      return EmptyState(
        icon: isCategoryEmpty
            ? Icons.layers_outlined
            : Icons.check_circle_outline_rounded,
        title: emptyText,
        message: isCategoryEmpty
            ? '点击下方按钮添加你的第一个${widget.category.label}订阅。'
            : null,
        action: isCategoryEmpty
            ? AppButton.primary(
                label: '添加订阅',
                icon: Icons.add_rounded,
                onPressed: widget.actions.addSubscription,
              )
            : null,
      );
    }

    if (widget.scope case HomeScopeFilter(filter: HomeFilter.byPlatform)) {
      final rollups = rollupByPlatform(shown);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rollups.length; i++) ...[
            if (i > 0) _inset(context),
            StaggeredEntrance(
              index: i,
              generationId: _generationId,
              itemKey: 'rollup:${rollups[i].platform.id}',
              registry: _registry,
              child: PlatformRollupRow(
                rollup: rollups[i],
                onTap: () =>
                    widget.actions.openPlatform(rollups[i].platform.id),
              ),
            ),
          ],
        ],
      );
    }

    final groups = groupHomeViews(shown);
    final pausedOpen =
        ref.watch(pausedExpandedProvider) || widget.scope is HomeScopePaused;

    var runningIndex = 0;
    final groupWidgets = <Widget>[];
    for (final g in groups) {
      final startIndex = runningIndex;
      final isCollapsed = g.kind == HomeGroupKind.paused && !pausedOpen;
      if (!isCollapsed) runningIndex += g.views.length;
      groupWidgets.add(
        _Group(
          group: g,
          collapsed: isCollapsed,
          onToggle:
              g.kind == HomeGroupKind.paused && widget.scope is! HomeScopePaused
              ? () => ref.read(pausedExpandedProvider.notifier).toggle()
              : null,
          selectedId: selectedId,
          expandedId: expandedId,
          startIndex: startIndex,
          generationId: _generationId,
          registry: _registry,
          actions: widget.actions,
          onToggleExpand: t.isDesktop
              ? null
              : (id) =>
                    ref.read(expandedSubscriptionProvider.notifier).toggle(id),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...groupWidgets,
        _Footer(views: shown),
        SizedBox(height: t.space.s8),
      ],
    );
  }

  static Widget _inset(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.only(
        left: t.isDesktop ? 52 : 48,
        right: t.isDesktop ? t.space.s2 : 0,
      ),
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
    required this.expandedId,
    required this.startIndex,
    required this.generationId,
    required this.registry,
    required this.actions,
    required this.onToggleExpand,
  });

  final HomeGroup group;
  final bool collapsed;
  final VoidCallback? onToggle;
  final String? selectedId;
  final String? expandedId;
  final int startIndex;
  final int generationId;
  final StaggeredRegistry registry;
  final HomeActions actions;
  final ValueChanged<String>? onToggleExpand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final urgent =
        group.kind == HomeGroupKind.overdue ||
        group.kind == HomeGroupKind.within7;
    final style = t.text.footnote.tabular.copyWith(
      color: urgent ? t.colors.textSecondary : t.colors.textTertiary,
      fontWeight: FontWeight.w500,
    );
    final header = Padding(
      padding: EdgeInsets.only(bottom: t.space.s1),
      child: Row(
        children: [
          Expanded(child: Text(group.kind.title, style: style)),
          Text(
            '${group.views.length}',
            style: t.text.footnote.tabular.copyWith(
              color: t.colors.textTertiary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (onToggle != null)
            Icon(
              collapsed
                  ? Icons.chevron_right_rounded
                  : Icons.expand_more_rounded,
              size: 16,
              color: t.colors.textTertiary,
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
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < group.views.length; i++) ...[
                        if (i > 0) _HomeGroupDivider(),
                        StaggeredEntrance(
                          index: startIndex + i,
                          generationId: generationId,
                          itemKey: group.views[i].subscription.id,
                          registry: registry,
                          child: SubscriptionRow(
                            key: ValueKey(group.views[i].subscription.id),
                            view: group.views[i],
                            selected:
                                group.views[i].subscription.id == selectedId,
                            expanded:
                                group.views[i].subscription.id == expandedId,
                            onToggleExpand: onToggleExpand == null
                                ? null
                                : () => onToggleExpand!(
                                    group.views[i].subscription.id,
                                  ),
                            onOpen: () =>
                                actions.openSubscription(group.views[i]),
                            onEdit: () =>
                                actions.editSubscription(group.views[i]),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _HomeGroupDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.only(
        left: t.isDesktop ? 52 : 48,
        right: t.isDesktop ? t.space.s2 : 0,
      ),
      child: const Divider(),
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
      style: t.text.footnote.tabular.copyWith(color: t.colors.textTertiary),
    );
  }
}
