import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/toast.dart';
import '../../accounts/view/platform_detail_view.dart';
import '../../subscriptions/view/open_subscription_editor.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import '../home_scope.dart';
import '../home_sections.dart';
import 'home_detail_overview.dart';
import 'home_list_sliver.dart';
import 'home_sidebar.dart';

/// Multi-pane home (V2 Obsidian / Porcelain): sidebar (or icon rail at medium
/// width) + list (360–446) + detail with shared-axis glide (`280ms decel`).
/// Shortcuts: ⌘N add, ⌘R refresh, ⌘F search, ⌘, settings.
class HomeWide extends ConsumerStatefulWidget {
  const HomeWide({super.key, required this.size});

  final WindowClass size;

  @override
  ConsumerState<HomeWide> createState() => _HomeWideState();
}

class _HomeWideState extends ConsumerState<HomeWide> {
  final _searchFocus = FocusNode(debugLabel: 'search');
  bool _refreshing = false;

  @override
  void dispose() {
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    final read = await refreshAll(ref);
    if (!mounted) return;
    setState(() => _refreshing = false);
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
    final scope = ref.watch(homeScopeStateProvider);
    final category = ref.watch(homeCategoryProvider);
    final selectedId = ref.watch(selectedSubscriptionProvider);
    final views = ref.watch(homeSubscriptionsProvider).value ?? const [];
    final selected = views
        .where((v) => v.subscription.id == selectedId)
        .firstOrNull;
    final expanded = widget.size == WindowClass.expanded;
    final width = MediaQuery.sizeOf(context).width;
    final listWidth = expanded
        ? (width * 0.36).clamp(t.layout.listMin, t.layout.listMax)
        : t.layout.listMin;
    final reduced = AppMotionV2.isReduced(context);

    final actions = HomeActions(
      openSubscription: (v) => ref
          .read(selectedSubscriptionProvider.notifier)
          .select(v.subscription.id),
      editSubscription: (v) =>
          openSubscriptionEditor(context, subscriptionId: v.subscription.id),
      openPlatform: (id) {
        ref.read(homeScopeStateProvider.notifier).set(HomeScope.platform(id));
        ref.read(selectedSubscriptionProvider.notifier).select(null);
      },
      addSubscription: () => openSubscriptionEditor(context),
    );

    final String? detailPlatform = switch (scope) {
      HomeScopePlatform(:final platformId) => platformId,
      _ => selected?.platform.id,
    };

    final title = switch (scope) {
      HomeScopeFilter(filter: HomeFilter.upcoming) => '即将到期',
      HomeScopeFilter(filter: HomeFilter.byPlatform) => '按平台',
      HomeScopeFilter() =>
        category == UiCategoryFilter.all ? '全部订阅' : category.label,
      HomeScopePaused() => '已暂停',
      HomeScopePlatform(:final platformId) =>
        views
                .where((v) => v.platform.id == platformId)
                .firstOrNull
                ?.platformName ??
            '平台',
    };

    final list = Column(
      children: [
        _Toolbar(
          title: title,
          trailing: [
            IconButton(
              tooltip: '刷新（⌘R）',
              onPressed: _refreshing ? null : _refresh,
              icon: _refreshing
                  ? const SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 18),
            ),
            AppButton.primary(
              label: '添加',
              icon: Icons.add_rounded,
              onPressed: () => openSubscriptionEditor(context),
              semanticLabel: '添加订阅（⌘N）',
            ),
          ],
        ),
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: t.space.s5,
                  vertical: t.space.s4,
                ),
                sliver: HomeListSliver(
                  actions: actions,
                  showSummary: scope is! HomeScopePlatform,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final detailKey = ValueKey(
      '${detailPlatform ?? 'overview'}:${selected?.subscription.id ?? ''}',
    );
    final detail = detailPlatform == null
        ? const HomeDetailOverview(key: ValueKey('overview'))
        : PlatformDetailView(
            key: detailKey,
            platformId: detailPlatform,
            highlightAccountId: selected?.account.id,
            embedded: true,
          );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): () =>
            openSubscriptionEditor(context),
        const SingleActivator(LogicalKeyboardKey.keyR, meta: true): _refresh,
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true):
            _searchFocus.requestFocus,
        const SingleActivator(LogicalKeyboardKey.comma, meta: true): () =>
            context.push(Routes.settings),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (expanded)
                  SizedBox(
                    width: t.layout.sidebar,
                    child: HomeSidebar(searchFocus: _searchFocus),
                  )
                else
                  const HomeRail(),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: t.colors.borderPane,
                ),
                SizedBox(width: listWidth, child: list),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: t.colors.borderPane,
                ),
                Expanded(
                  child: ColoredBox(
                    color: t.colors.bgCanvas,
                    child: AnimatedSwitcher(
                      duration: reduced
                          ? AppMotionV2.reduced
                          : AppMotionV2.base,
                      switchInCurve: AppMotionV2.decel,
                      switchOutCurve: AppMotionV2.exit,
                      transitionBuilder: (child, animation) {
                        if (reduced) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        }
                        return FadeTransition(
                          opacity: animation,
                          child: AnimatedBuilder(
                            animation: animation,
                            child: child,
                            builder: (context, cWidget) => Transform.translate(
                              offset: Offset((1.0 - animation.value) * 14.0, 0),
                              child: cWidget,
                            ),
                          ),
                        );
                      },
                      child: detail,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.title, required this.trailing});

  final String title;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: EdgeInsets.symmetric(horizontal: t.space.s4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.colors.borderPane)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: t.text.headline.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          for (final w in trailing) ...[SizedBox(width: t.space.s1), w],
        ],
      ),
    );
  }
}
