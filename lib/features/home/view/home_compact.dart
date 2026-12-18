import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../../shared/widgets/toast.dart';
import '../../subscriptions/view/open_subscription_editor.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import 'home_list_sliver.dart';
import 'sync_status_text.dart';

/// Phone home: large title that collapses into the bar, ⚙ left, + right,
/// pull to refresh.
class HomeCompact extends ConsumerStatefulWidget {
  const HomeCompact({super.key});

  @override
  ConsumerState<HomeCompact> createState() => _HomeCompactState();
}

class _HomeCompactState extends ConsumerState<HomeCompact> {
  final _scroll = ScrollController();
  bool _collapsed = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final collapsed = _scroll.offset > 40;
      if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
    });
  }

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
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        edgeOffset: kToolbarHeight + MediaQuery.paddingOf(context).top,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              leading: TactileScale(
                child: IconButton(
                  tooltip: '设置',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => context.push(Routes.settings),
                ),
              ),
              title: AnimatedOpacity(
                opacity: _collapsed ? 1 : 0,
                duration: t.motion.fast,
                child: const Text('订阅'),
              ),
              actions: [
                TactileScale(
                  child: IconButton(
                    tooltip: '添加订阅',
                    icon: const Icon(Icons.add_rounded, size: 26),
                    onPressed: () => openSubscriptionEditor(context),
                  ),
                ),
                SizedBox(width: t.space.s1),
              ],
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                t.space.s4,
                0,
                t.space.s4,
                t.space.s2,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Semantics(
                      header: true,
                      child: Text('订阅', style: t.text.largeTitle),
                    ),
                    const Spacer(),
                    Flexible(
                      child: SyncStatusText(
                        onTap: () => context.push(Routes.syncSettings),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: t.space.s4),
              sliver: HomeListSliver(actions: actions),
            ),
            SliverToBoxAdapter(
              child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
            ),
          ],
        ),
      ),
    );
  }
}
