import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../../shared/widgets/toast.dart';
import '../../settings/view/settings_page.dart';
import '../../subscriptions/view/open_subscription_editor.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import 'home_list_sliver.dart';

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

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final read = await refreshAll(ref);
    if (!mounted) return;
    final sync = ref.read(syncStateProvider).value;
    final message = read > 0
        ? '已更新 $read 个账号'
        : switch (sync) {
            SyncIdle() => '已同步',
            SyncError() => '同步失败，请稍后重试',
            SyncOffline() => '当前离线，联网后自动同步',
            SyncCloudUnavailable() => '云端暂时不可用',
            _ => '已刷新',
          };
    showToast(context, message);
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
                    Flexible(
                      child: _HomeSyncCapsule(
                        onTap: () => context.push(Routes.syncSettings),
                      ),
                    ),
                  ],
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

    final bool signedIn = switch (state) {
      SyncIdle() ||
      SyncSyncing() ||
      SyncOffline() ||
      SyncError() ||
      SyncCloudUnavailable() => true,
      _ => false,
    };

    final String label;
    final Color? dotColor;
    if (!signedIn) {
      label = '登录同步';
      dotColor = null;
    } else {
      final emailPrefix = _emailPrefix(state?.email);
      switch (state!) {
        case SyncIdle():
          label = emailPrefix ?? '已同步';
          dotColor = c.okFg;
        case SyncSyncing():
          label = '同步中…';
          dotColor = c.accent;
        case SyncOffline():
          label = '离线';
          dotColor = c.textTertiary;
        case SyncError():
          label = '同步失败';
          dotColor = c.dangerFg;
        case SyncCloudUnavailable():
          label = '云端不可用';
          dotColor = c.warningFg;
        default:
          label = '登录同步';
          dotColor = null;
      }
    }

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
                    Icon(Icons.cloud_outlined, size: 13, color: c.textPrimary),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.text.footnote.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: signedIn ? c.textSecondary : c.textPrimary,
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
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onAddTap,
                        child: SizedBox(
                          width: 48,
                          height: 38,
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
