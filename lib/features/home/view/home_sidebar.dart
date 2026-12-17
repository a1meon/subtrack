import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../home_controller.dart';
import '../home_scope.dart';
import '../home_sections.dart';
import 'sync_status_text.dart';

/// Mac sidebar (docs/design/04 §6): search, 全部 / 即将到期 / 已暂停 with
/// counts, platforms, settings and sync status at the bottom.
class HomeSidebar extends ConsumerWidget {
  const HomeSidebar({super.key, required this.searchFocus});

  final FocusNode searchFocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final views = ref.watch(homeSubscriptionsProvider).value ?? const [];
    final scope = ref.watch(homeScopeStateProvider);
    final rollups = rollupByPlatform(views);
    void go(HomeScope s) {
      ref.read(homeScopeStateProvider.notifier).set(s);
      ref.read(selectedSubscriptionProvider.notifier).select(null);
    }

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
            TextField(
              focusNode: searchFocus,
              onChanged: ref.read(homeSearchProvider.notifier).set,
              style: t.text.body,
              decoration: InputDecoration(
                hintText: '搜索 ⌘F',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 16,
                  color: t.colors.textTertiary,
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 28),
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
                    selected:
                        scope == const HomeScope.filter(HomeFilter.all) ||
                        scope == const HomeScope.filter(HomeFilter.byPlatform),
                    onTap: () => go(const HomeScope.filter(HomeFilter.all)),
                  ),
                  SidebarItem(
                    icon: Icons.warning_amber_rounded,
                    label: '即将到期',
                    count: views.where(isUpcoming).length,
                    color: t.colors.dangerFg,
                    selected:
                        scope == const HomeScope.filter(HomeFilter.upcoming),
                    onTap: () =>
                        go(const HomeScope.filter(HomeFilter.upcoming)),
                  ),
                  SidebarItem(
                    icon: Icons.pause_circle_outline_rounded,
                    label: '已暂停',
                    count: views.where(isPaused).length,
                    selected: scope is HomeScopePaused,
                    onTap: () => go(const HomeScope.paused()),
                  ),
                  Semantics(
                    header: true,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        t.space.s2,
                        t.space.s4,
                        t.space.s2,
                        t.space.s1,
                      ),
                      child: Text(
                        '平台',
                        style: t.text.footnote.copyWith(
                          color: t.colors.textTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  for (final r in rollups)
                    SidebarItem(
                      leading: PlatformAvatar(platform: r.platform, size: 20),
                      label: r.platform.name,
                      count: r.accountCount,
                      countLabel: '${r.accountCount} 个账号',
                      selected:
                          scope is HomeScopePlatform &&
                          scope.platformId == r.platform.id,
                      onTap: () => go(HomeScope.platform(r.platform.id)),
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
}

/// One sidebar row: icon or avatar, label, count; selected = accent soft.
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
    final fg = selected ? t.colors.accent : (color ?? t.colors.textPrimary);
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
        child: Material(
          color: selected ? t.colors.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          child: InkWell(
            borderRadius: BorderRadius.circular(7),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 28),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: t.space.s2,
                  vertical: t.space.s1,
                ),
                child: Row(
                  children: [
                    leading ?? Icon(icon, size: 16, color: fg),
                    SizedBox(width: t.space.s2),
                    Expanded(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: t.text.body.copyWith(
                          color: fg,
                          fontWeight: selected ? FontWeight.w600 : null,
                        ),
                      ),
                    ),
                    if (trailing != null)
                      Text(
                        trailing,
                        style: t.text.footnote.copyWith(
                          color: t.colors.textTertiary,
                        ),
                      ),
                  ],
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
    final views = ref.watch(homeSubscriptionsProvider).value ?? const [];
    final scope = ref.watch(homeScopeStateProvider);
    void go(HomeScope s) {
      ref.read(homeScopeStateProvider.notifier).set(s);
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
                  backgroundColor: selected ? t.colors.accentSoft : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(t.radius.sm),
                  ),
                ),
                icon: icon,
              ),
            ),
          ),
        );
    Icon ic(IconData d, bool sel, [Color? c]) => Icon(
      d,
      size: 20,
      color: sel ? t.colors.accent : (c ?? t.colors.textSecondary),
    );
    final all = scope is HomeScopeFilter && scope.filter != HomeFilter.upcoming;
    final up = scope == const HomeScope.filter(HomeFilter.upcoming);
    return Container(
      width: 64,
      color: t.colors.bgSidebar,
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
            ic(Icons.warning_amber_rounded, up, t.colors.dangerFg),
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
