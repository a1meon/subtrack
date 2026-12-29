import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/env.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../../shared/widgets/toast.dart';
import '../../../standalone/mac_email_auth.dart';
import '../../settings/view/settings_page.dart';
import '../../subscriptions/view/open_subscription_editor.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import 'home_list_sliver.dart';
import 'home_search_field.dart';

/// Phone shell (`< 600px`):
/// - Clean top header with aligned `订阅` title + clickable `登录同步` pill.
/// - Fixed bottom navigation bar: `订阅` left · centered solid `+` · `设置` right.
class HomeCompact extends ConsumerStatefulWidget {
  const HomeCompact({super.key});

  @override
  ConsumerState<HomeCompact> createState() => _HomeCompactState();
}

class _HomeCompactState extends ConsumerState<HomeCompact> {
  final _scroll = ScrollController();
  int _tabIndex = 0;
  bool _searchOpen = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final result = await refreshAll(ref);
    if (!mounted) return;
    showToast(
      context,
      refreshMessage(result, ref.read(syncStateProvider).value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final actions = HomeActions(
      openSubscription: (v) =>
          context.push(Routes.platform(v.platform.id, accountId: v.account.id)),
      openNext: (v) => ref
          .read(expandedSubscriptionProvider.notifier)
          .expand(v.subscription.id),
      editSubscription: (v) =>
          openSubscriptionEditor(context, subscriptionId: v.subscription.id),
      openPlatform: (id) => context.push(Routes.platform(id)),
      addSubscription: () => openSubscriptionEditor(context),
    );

    final hasItems =
        ref.watch(homeSubscriptionsProvider).value?.isNotEmpty ?? false;
    final searching =
        hasItems && (_searchOpen || ref.watch(homeSearchProvider).isNotEmpty);

    final subscriptionsTab = SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                t.space.s5,
                t.space.s3 + 2,
                t.space.s5,
                t.space.s3,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Semantics(
                      header: true,
                      child: Text('订阅', style: t.text.largeTitle),
                    ),
                    SizedBox(width: t.space.s3),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (hasItems)
                            IconButton(
                              key: const ValueKey('home_search_button'),
                              tooltip: '搜索',
                              onPressed: () =>
                                  setState(() => _searchOpen = true),
                              icon: const Icon(Icons.search_rounded, size: 21),
                            ),
                          Flexible(
                            child: _HomeSyncCapsule(
                              onTap: () => context.push(
                                macLoginEnabled
                                    ? Routes.macAccount
                                    : Routes.syncSettings,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: AnimatedSize(
                duration: AppMotionV2.durationOf(context, AppMotionV2.step),
                curve: AppMotionV2.decel,
                alignment: Alignment.topCenter,
                child: !searching
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: EdgeInsets.fromLTRB(
                          t.space.s5,
                          0,
                          t.space.s5,
                          t.space.s3,
                        ),
                        child: HomeSearchField(
                          hintText: '搜索平台、账号或套餐',
                          autofocus: _searchOpen,
                          onClose: () => setState(() => _searchOpen = false),
                        ),
                      ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: t.space.s5),
              sliver: HomeListSliver(actions: actions),
            ),
            SliverToBoxAdapter(child: SizedBox(height: t.space.s6)),
          ],
        ),
      ),
    );

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [subscriptionsTab, const SettingsPage(embedded: true)],
      ),
      bottomNavigationBar: _CompactBottomBar(
        currentIndex: _tabIndex,
        onSelectTab: (index) => setState(() => _tabIndex = index),
        onAddTap: () => openSubscriptionEditor(context),
      ),
    );
  }
}

class _HomeSyncCapsule extends ConsumerWidget {
  const _HomeSyncCapsule({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final c = t.colors;
    final state = ref.watch(syncStateProvider).value;
    final pending = ref.watch(pendingChangesProvider).value ?? 0;

    final (label, dotColor) = macLoginEnabled
        ? (
            ref.watch(macAccountProvider) == null
                ? '登录 SubTrack'
                : 'SubTrack 账号',
            null,
          )
        : switch (state) {
            null => ('云同步', null),
            SyncNotConfigured() when AppEnv.hasSupabase => (
              '云同步 · 未连接',
              c.warningFg,
            ),
            SyncNotConfigured() => ('云同步 · 仅本地', null),
            SyncSignedOut() => (AppEnv.localTrial ? '模拟同步' : '登录同步', null),
            SyncIdle() when pending > 0 => ('待同步 $pending', c.warningFg),
            SyncIdle() when AppEnv.localTrial => ('模拟已同步', c.okFg),
            SyncIdle() => (_emailPrefix(state.email) ?? '已同步', c.okFg),
            SyncSyncing() => ('同步中…', c.accent),
            SyncOffline() => ('离线', c.textTertiary),
            SyncError() => ('同步失败', c.dangerFg),
            SyncCloudUnavailable() => ('云端不可用', c.warningFg),
          };

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: TactileScale(
        child: Material(
          key: const ValueKey('home_sync_capsule'),
          color: c.bgSubtle,
          borderRadius: BorderRadius.circular(t.radius.full),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            hoverColor: c.bgHover,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (dotColor != null)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    )
                  else
                    Icon(
                      macLoginEnabled
                          ? Icons.person_outline_rounded
                          : state is SyncNotConfigured
                          ? Icons.cloud_off_outlined
                          : Icons.cloud_outlined,
                      size: 13,
                      color: c.textPrimary,
                    ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.text.footnote.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: state is SyncSignedOut
                            ? c.textPrimary
                            : c.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String? _emailPrefix(String? email) {
    final trimmed = email?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final at = trimmed.indexOf('@');
    final prefix = at > 0 ? trimmed.substring(0, at) : trimmed;
    return prefix.length > 12 ? '${prefix.substring(0, 12)}…' : prefix;
  }
}

class _CompactBottomBar extends StatelessWidget {
  const _CompactBottomBar({
    required this.currentIndex,
    required this.onSelectTab,
    required this.onAddTap,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return DecoratedBox(
      key: const ValueKey('compact_bottom_nav'),
      decoration: BoxDecoration(
        color: c.bgCanvas,
        border: Border(top: BorderSide(color: c.borderHairline, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: _BottomNavTab(
                  key: const ValueKey('bottom_tab_subscriptions'),
                  icon: currentIndex == 0
                      ? Icons.layers_rounded
                      : Icons.layers_outlined,
                  label: '订阅',
                  selected: currentIndex == 0,
                  onTap: () => onSelectTab(0),
                ),
              ),
              Semantics(
                button: true,
                label: '添加订阅',
                excludeSemantics: true,
                child: Tooltip(
                  message: '添加订阅',
                  child: TactileScale(
                    child: Material(
                      key: const ValueKey('bottom_nav_add_button'),
                      color: c.accent,
                      borderRadius: BorderRadius.circular(24),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onAddTap,
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.add_rounded,
                            size: 22,
                            color: c.textOnAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _BottomNavTab(
                  key: const ValueKey('bottom_tab_settings'),
                  icon: currentIndex == 1
                      ? Icons.settings_rounded
                      : Icons.settings_outlined,
                  label: '设置',
                  selected: currentIndex == 1,
                  onTap: () => onSelectTab(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavTab extends StatelessWidget {
  const _BottomNavTab({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final color = selected ? c.textPrimary : c.textTertiary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.2),
              style: t.text.caption.copyWith(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
