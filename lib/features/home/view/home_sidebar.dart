import 'dart:ui' show lerpDouble;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../standalone/mac_email_auth.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import '../home_scope.dart';
import '../home_sections.dart';
import 'home_search_field.dart';
import 'sync_status_text.dart';

/// Left navigation of the multi-pane home: search, global views, categories,
/// platforms, then account / sync and settings pinned to the bottom.
///
/// Expanded and collapsed are the same tree. Every entry keeps its order,
/// row height and icon slot; collapsing only narrows the pane and fades the
/// labels, so nothing jumps to another place.
class HomeSidebar extends ConsumerWidget {
  const HomeSidebar({
    super.key,
    required this.collapsed,
    required this.searchFocus,
    required this.onSearch,
  });

  final bool collapsed;
  final FocusNode searchFocus;

  /// Search entry of the collapsed pane.
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final topInset = MediaQuery.paddingOf(context).top;
    // Leaves room for the window buttons drawn over the content.
    final railWidth = topInset > 0 ? 78.0 : 64.0;
    const pad = 10.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: collapsed ? 0 : 1),
      duration: AppMotionV2.isReduced(context)
          ? Duration.zero
          : AppMotionV2.smooth,
      curve: AppMotionV2.decel,
      builder: (context, open, _) => ColoredBox(
        color: t.colors.bgSidebar,
        child: SizedBox(
          width: lerpDouble(railWidth, t.layout.sidebar, open),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              pad,
              t.space.s3 + topInset,
              pad,
              t.space.s3,
            ),
            child: _SidebarExpansion(
              open: open,
              iconSlot: lerpDouble(railWidth - pad * 2, 32, open)!,
              child: _content(context, ref),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final query = ref.watch(homeSearchProvider);
    final views = (ref.watch(homeSubscriptionsProvider).value ?? const [])
        .where((v) => matchesQuery(v, query))
        .toList();
    final scope = ref.watch(homeScopeStateProvider);
    final category = ref.watch(homeCategoryProvider);
    final rollups = rollupByPlatform(views);
    final upcoming = views.where(isUpcoming).length;
    final categories = [
      for (final cat in UiCategoryFilter.values.skip(1))
        if (cat == category || views.any(cat.matchesView)) cat,
    ];

    void goScope(HomeScope s, {UiCategoryFilter cat = UiCategoryFilter.all}) {
      ref.read(homeScopeStateProvider.notifier).set(s);
      ref.read(homeCategoryProvider.notifier).set(cat);
      ref.read(selectedSubscriptionProvider.notifier).select(null);
    }

    final isAllScope =
        scope == const HomeScope.filter(HomeFilter.all) ||
        scope == const HomeScope.filter(HomeFilter.byPlatform);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (collapsed)
          SidebarItem(
            icon: Icons.search_rounded,
            label: '搜索',
            tooltip: '搜索（⌘F）',
            selected: query.isNotEmpty,
            onTap: onSearch,
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: HomeSearchField(focusNode: searchFocus),
          ),
        SizedBox(height: t.space.s2),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              SidebarItem(
                icon: Icons.grid_view_rounded,
                label: '全部订阅',
                count: views.length,
                selected: isAllScope && category == UiCategoryFilter.all,
                onTap: () => goScope(const HomeScope.filter(HomeFilter.all)),
              ),
              SidebarItem(
                icon: Icons.schedule_rounded,
                label: '即将到期',
                count: upcoming,
                color: upcoming > 0 ? t.colors.dangerFg : null,
                selected: scope == const HomeScope.filter(HomeFilter.upcoming),
                onTap: () =>
                    goScope(const HomeScope.filter(HomeFilter.upcoming)),
              ),
              SidebarItem(
                icon: Icons.pause_circle_outline_rounded,
                label: '已暂停',
                count: views.where(isPaused).length,
                selected: scope is HomeScopePaused,
                onTap: () => goScope(const HomeScope.paused()),
              ),
              // Categories without subscriptions would only push the
              // platforms out of view; the bar above the list has them all.
              if (categories.isNotEmpty) const _SidebarGroupHeader(label: '分类'),
              for (final cat in categories)
                SidebarItem(
                  icon: _categoryIcon(cat),
                  label: cat.label,
                  count: _nonZero(views.where(cat.matchesView).length),
                  selected: isAllScope && category == cat,
                  onTap: () =>
                      goScope(const HomeScope.filter(HomeFilter.all), cat: cat),
                ),
              if (rollups.isNotEmpty) const _SidebarGroupHeader(label: '平台'),
              for (final r in rollups)
                SidebarItem(
                  leading: PlatformAvatar(platform: r.platform, size: 20),
                  label: r.platform.name,
                  count: r.accountCount,
                  countLabel: '${r.accountCount} 个账号',
                  selected:
                      scope is HomeScopePlatform &&
                      scope.platformId == r.platform.id,
                  onTap: () => goScope(HomeScope.platform(r.platform.id)),
                ),
            ],
          ),
        ),
        const Divider(),
        SizedBox(height: t.space.s1),
        if (macLoginEnabled)
          SidebarItem(
            icon: Icons.account_circle_outlined,
            label: ref.watch(macAccountProvider) == null
                ? '登录 SubTrack'
                : 'SubTrack 账号',
            onTap: () => context.push(Routes.macAccount),
          )
        else
          SidebarItem(
            icon: ref.watch(syncStateProvider).value is SyncNotConfigured
                ? Icons.cloud_off_outlined
                : Icons.cloud_outlined,
            label: '云同步',
            labelChild: const SyncStatusText(showIcon: false),
            onTap: () => context.push(Routes.syncSettings),
          ),
        SidebarItem(
          icon: Icons.settings_outlined,
          label: '设置',
          trailingText: '⌘,',
          onTap: () => context.push(Routes.settings),
        ),
      ],
    );
  }

  static int? _nonZero(int count) => count > 0 ? count : null;

  static IconData _categoryIcon(UiCategoryFilter cat) => switch (cat) {
    UiCategoryFilter.all => Icons.grid_view_rounded,
    UiCategoryFilter.ai => Icons.auto_awesome_outlined,
    UiCategoryFilter.video => Icons.play_circle_outline_rounded,
    UiCategoryFilter.music => Icons.music_note_rounded,
    UiCategoryFilter.vpn => Icons.public_rounded,
    UiCategoryFilter.design => Icons.palette_outlined,
    UiCategoryFilter.development => Icons.code_rounded,
    UiCategoryFilter.cloudStorage => Icons.cloud_outlined,
    UiCategoryFilter.productivity => Icons.work_outline_rounded,
    UiCategoryFilter.membership => Icons.shopping_bag_outlined,
    UiCategoryFilter.security => Icons.shield_outlined,
    UiCategoryFilter.other => Icons.more_horiz_rounded,
  };
}

/// How far the pane is open (0 = icons only, 1 = full), for its rows.
class _SidebarExpansion extends InheritedWidget {
  const _SidebarExpansion({
    required this.open,
    required this.iconSlot,
    required super.child,
  });

  final double open;
  final double iconSlot;

  /// Labels fade in over the second half of the movement.
  double get labelOpacity => ((open - 0.45) / 0.55).clamp(0.0, 1.0);

  static _SidebarExpansion of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SidebarExpansion>()!;

  @override
  bool updateShouldNotify(_SidebarExpansion old) =>
      open != old.open || iconSlot != old.iconSlot;
}

class _SidebarGroupHeader extends StatelessWidget {
  const _SidebarGroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final opacity = _SidebarExpansion.of(context).labelOpacity;
    return Semantics(
      header: true,
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          t.space.s2,
          t.space.s4,
          t.space.s2,
          t.space.s1,
        ),
        // Same height either way; a hairline stands in for the label.
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: opacity,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                heightFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: t.text.footnote.copyWith(
                    color: t.colors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            if (opacity < 1)
              Positioned.fill(
                child: Opacity(
                  opacity: 1 - opacity,
                  child: const Center(child: Divider()),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One navigation row: icon or avatar in a fixed slot, label, tabular count.
/// Shows its label as a tooltip once the pane is collapsed.
class SidebarItem extends StatelessWidget {
  const SidebarItem({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.labelChild,
    this.tooltip,
    this.count,
    this.countLabel,
    this.trailingText,
    this.color,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? leading;

  /// Replaces the visible label, e.g. a live status.
  final Widget? labelChild;
  final String? tooltip;
  final int? count;
  final String? countLabel;
  final String? trailingText;
  final Color? color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final pane = _SidebarExpansion.of(context);
    final fg = selected ? c.textPrimary : (color ?? c.textSecondary);
    final trailing = trailingText ?? (count == null ? null : '$count');
    final radius = BorderRadius.circular(8);
    final row = Semantics(
      button: true,
      selected: selected,
      label: [
        label,
        ?(countLabel ?? (count == null ? null : '$count 项')),
      ].join('，'),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: AnimatedContainer(
          duration: AppMotionV2.durationOf(context, AppMotionV2.hover),
          curve: AppMotionV2.standard,
          decoration: BoxDecoration(
            color: selected ? c.bgSelected : Colors.transparent,
            borderRadius: radius,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              hoverColor: c.bgHover,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: t.isDesktop ? 32 : 44),
                child: Row(
                  children: [
                    SizedBox(
                      width: pane.iconSlot,
                      child: Center(
                        child: leading ?? Icon(icon, size: 17, color: fg),
                      ),
                    ),
                    if (pane.labelOpacity > 0) ...[
                      Expanded(
                        child: Opacity(
                          opacity: pane.labelOpacity,
                          child:
                              labelChild ??
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.text.body.copyWith(
                                  color: fg,
                                  fontWeight: selected
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                ),
                              ),
                        ),
                      ),
                      if (trailing != null && pane.open > 0.7)
                        Padding(
                          padding: EdgeInsets.only(right: t.space.s2),
                          child: Opacity(
                            opacity: pane.labelOpacity,
                            child: Text(
                              trailing,
                              style: t.text.footnote.tabular.copyWith(
                                color: c.textTertiary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (pane.open > 0) return row;
    return Tooltip(message: tooltip ?? label, child: row);
  }
}
