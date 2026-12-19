import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import '../home_scope.dart';
import '../home_sections.dart';
import 'sync_status_text.dart';

/// Mac sidebar (V2 Obsidian / Porcelain): search, global views, categories
/// synchronized with the middle sliding category rail, platforms, settings and
/// sync status.
class HomeSidebar extends ConsumerWidget {
  const HomeSidebar({super.key, required this.searchFocus});

  final FocusNode searchFocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final query = ref.watch(homeSearchProvider);
    final views = (ref.watch(homeSubscriptionsProvider).value ?? const [])
        .where((v) => matchesQuery(v, query))
        .toList();
    final scope = ref.watch(homeScopeStateProvider);
    final category = ref.watch(homeCategoryProvider);
    final rollups = rollupByPlatform(views);

    void goScope(HomeScope s, {UiCategoryFilter cat = UiCategoryFilter.all}) {
      ref.read(homeScopeStateProvider.notifier).set(s);
      ref.read(homeCategoryProvider.notifier).set(cat);
      ref.read(selectedSubscriptionProvider.notifier).select(null);
    }

    final isAllScope =
        scope == const HomeScope.filter(HomeFilter.all) ||
        scope == const HomeScope.filter(HomeFilter.byPlatform);

    return ColoredBox(
      color: t.colors.bgSidebar,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          t.space.s2 + 2,
          t.space.s3,
          t.space.s2 + 2,
          t.space.s3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 30,
              child: TextField(
                focusNode: searchFocus,
                onChanged: (q) {
                  ref.read(homeSearchProvider.notifier).set(q);
                  if (q.trim().isNotEmpty) {
                    goScope(const HomeScope.filter(HomeFilter.all));
                  }
                },
                style: t.text.body,
                decoration: InputDecoration(
                  hintText: '搜索 ⌘F',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: t.colors.borderStrong,
                      width: 1,
                    ),
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 15,
                    color: t.colors.textTertiary,
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 28),
                ),
              ),
            ),
            SizedBox(height: t.space.s3),
            Expanded(
              child: ListView(
                children: [
                  SidebarItem(
                    icon: Icons.grid_view_rounded,
                    label: '全部订阅',
                    count: views.length,
                    selected: isAllScope && category == UiCategoryFilter.all,
                    onTap: () =>
                        goScope(const HomeScope.filter(HomeFilter.all)),
                  ),
                  SidebarItem(
                    icon: Icons.schedule_rounded,
                    label: '即将到期',
                    count: views.where(isUpcoming).length,
                    color: views.where(isUpcoming).isNotEmpty
                        ? t.colors.dangerFg
                        : null,
                    selected:
                        scope == const HomeScope.filter(HomeFilter.upcoming),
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
                  const _SidebarGroupHeader(label: '分类'),
                  for (final cat in UiCategoryFilter.values.skip(1))
                    SidebarItem(
                      icon: _categoryIcon(cat),
                      label: cat.label,
                      count: _nonZero(views.where(cat.matchesView).length),
                      selected: isAllScope && category == cat,
                      onTap: () => goScope(
                        const HomeScope.filter(HomeFilter.all),
                        cat: cat,
                      ),
                    ),
                  const _SidebarGroupHeader(label: '平台'),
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
            SidebarItem(
              icon: Icons.settings_outlined,
              label: '设置',
              trailingText: '⌘,',
              onTap: () => context.push(Routes.settings),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: t.space.s2,
                vertical: t.space.s1,
              ),
              child: SyncStatusText(
                onTap: () => context.push(Routes.syncSettings),
              ),
            ),
          ],
        ),
      ),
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

class _SidebarGroupHeader extends StatelessWidget {
  const _SidebarGroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      header: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          t.space.s2,
          t.space.s4,
          t.space.s2,
          t.space.s1,
        ),
        child: Text(
          label,
          style: t.text.footnote.copyWith(
            color: t.colors.textTertiary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// One sidebar row: icon or avatar, label, tabular count; selected = `bg.selected`.
class SidebarItem extends StatelessWidget {
  const SidebarItem({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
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
  final int? count;
  final String? countLabel;
  final String? trailingText;
  final Color? color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final fg = selected ? c.textPrimary : (color ?? c.textSecondary);
    final trailing = trailingText ?? (count == null ? null : '$count');
    return Semantics(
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
          duration: AppMotionV2.hover,
          curve: AppMotionV2.standard,
          decoration: BoxDecoration(
            color: selected ? c.bgSelected : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              hoverColor: c.bgHover,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 30),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: t.space.s2,
                    vertical: t.space.s1,
                  ),
                  child: Row(
                    children: [
                      leading ?? Icon(icon, size: 15, color: fg),
                      SizedBox(width: t.space.s2),
                      Expanded(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: t.text.body.copyWith(
                            color: selected ? c.textPrimary : fg,
                            fontWeight: selected
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (trailing != null)
                        Text(
                          trailing,
                          style: t.text.footnote.tabular.copyWith(
                            color: c.textTertiary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Medium-width icon rail: same destinations as [HomeSidebar], icons only
/// with tooltips.
class HomeRail extends ConsumerWidget {
  const HomeRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final c = t.colors;
    final views = ref.watch(homeSubscriptionsProvider).value ?? const [];
    final scope = ref.watch(homeScopeStateProvider);
    void go(HomeScope s) {
      ref.read(homeScopeStateProvider.notifier).set(s);
      ref.read(homeCategoryProvider.notifier).set(UiCategoryFilter.all);
      ref.read(selectedSubscriptionProvider.notifier).select(null);
    }

    Widget item(String tip, Widget icon, bool selected, VoidCallback onTap) =>
        Padding(
          padding: EdgeInsets.symmetric(vertical: t.space.s1),
          child: Tooltip(
            message: tip,
            child: Semantics(
              selected: selected,
              child: IconButton(
                onPressed: onTap,
                isSelected: selected,
                style: IconButton.styleFrom(
                  backgroundColor: selected ? c.bgSelected : null,
                  hoverColor: c.bgHover,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(t.radius.sm),
                  ),
                ),
                icon: icon,
              ),
            ),
          ),
        );
    Icon ic(IconData d, bool sel, [Color? color]) => Icon(
      d,
      size: 20,
      color: sel ? c.textPrimary : (color ?? c.textSecondary),
    );
    final all = scope is HomeScopeFilter && scope.filter != HomeFilter.upcoming;
    final up = scope == const HomeScope.filter(HomeFilter.upcoming);
    return Container(
      width: 64,
      color: c.bgSidebar,
      padding: EdgeInsets.symmetric(vertical: t.space.s3),
      child: Column(
        children: [
          item(
            '全部订阅',
            ic(Icons.grid_view_rounded, all),
            all,
            () => go(const HomeScope.filter(HomeFilter.all)),
          ),
          item(
            '即将到期',
            ic(Icons.schedule_rounded, up, c.dangerFg),
            up,
            () => go(const HomeScope.filter(HomeFilter.upcoming)),
          ),
          item(
            '已暂停',
            ic(Icons.pause_circle_outline_rounded, scope is HomeScopePaused),
            scope is HomeScopePaused,
            () => go(const HomeScope.paused()),
          ),
          const Divider(indent: 16, endIndent: 16),
          Expanded(
            child: ListView(
              children: [
                for (final r in rollupByPlatform(views))
                  item(
                    r.platform.name,
                    PlatformAvatar(platform: r.platform, size: 24),
                    scope is HomeScopePlatform &&
                        scope.platformId == r.platform.id,
                    () => go(HomeScope.platform(r.platform.id)),
                  ),
              ],
            ),
          ),
          item(
            '设置',
            ic(Icons.settings_outlined, false),
            false,
            () => context.push(Routes.settings),
          ),
        ],
      ),
    );
  }
}
