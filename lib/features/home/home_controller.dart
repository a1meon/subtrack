import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/di.dart';
import '../../data/repositories/sync_state.dart';
import '../../data/sync/sync_engine.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/entities/read_status.dart';
import '../../domain/entities/subscription_view.dart';
import '../../domain/value_objects/monthly_total.dart';
import '../../shared/quota_format.dart';
import 'home_scope.dart';

part 'home_controller.g.dart';

/// Outcome of [refreshAll]: accounts updated, and accounts whose login has
/// expired so nothing could be read.
typedef RefreshResult = ({int updated, int needsLogin});

/// One line for the toast after a refresh.
String refreshMessage(RefreshResult result, SyncState? sync) {
  final expired = result.needsLogin > 0
      ? '${result.needsLogin} 个账号需要重新登录'
      : null;
  if (result.updated > 0) {
    return ['已更新 ${result.updated} 个账号', ?expired].join('，');
  }
  return expired ??
      switch (sync) {
        SyncIdle() => '已同步',
        SyncError() => '同步失败，请稍后重试',
        SyncOffline() => '当前离线，联网后自动同步',
        SyncCloudUnavailable() => '云端暂时不可用',
        _ => '已刷新',
      };
}

/// Home list, sorted by next due date (§13 `watchHome`).
@riverpod
Stream<List<SubscriptionView>> homeSubscriptions(Ref ref) =>
    ref.watch(subscriptionRepositoryProvider).watchHome();

/// Monthly totals per currency.
@riverpod
Stream<List<MonthlyTotal>> homeMonthlyTotals(Ref ref) =>
    ref.watch(costSummaryServiceProvider).watchMonthlyTotals();

/// Cloud sync state for the status line under the title.
@riverpod
Stream<SyncState> syncState(Ref ref) =>
    ref.watch(syncServiceProvider).watchState();

final pendingChangesProvider = StreamProvider.autoDispose<int>((ref) {
  final sync = ref.watch(syncServiceProvider);
  return sync is SyncEngine ? sync.watchPendingCount() : Stream.value(0);
});

/// What the list shows: a filter segment, paused only, or one platform.
@Riverpod(keepAlive: true)
class HomeScopeState extends _$HomeScopeState {
  @override
  HomeScope build() => const HomeScope.filter(HomeFilterKind.all);

  void set(HomeScope scope) => state = scope;
}

/// Summary card shows monthly (false) or yearly (true) amounts.
@Riverpod(keepAlive: true)
class ShowYearly extends _$ShowYearly {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Whether the user collapsed the sidebar on a wide window; remembered on
/// this device.
final sidebarCollapsedProvider = NotifierProvider<SidebarCollapsed, bool>(
  SidebarCollapsed.new,
);

class SidebarCollapsed extends Notifier<bool> {
  static const _key = 'sidebarCollapsed';
  bool _touched = false;

  @override
  bool build() {
    unawaited(_load());
    return false;
  }

  Future<void> _load() async {
    try {
      final json = await ref
          .read(deviceSettingsStoreProvider)
          .watchJson(_key)
          .first;
      if (ref.mounted && !_touched) state = json?['value'] == true;
    } on Object {
      // Unreadable setting: keep the sidebar open.
    }
  }

  void toggle() {
    _touched = true;
    state = !state;
    unawaited(
      ref
          .read(deviceSettingsStoreProvider)
          .putJson(_key, {'value': state})
          .catchError((Object _) {}),
    );
  }
}

/// Search text (Mac sidebar, ⌘F).
@Riverpod(keepAlive: true)
class HomeSearch extends _$HomeSearch {
  @override
  String build() => '';

  void set(String query) => state = query;
}

/// Whether the "已暂停" group is expanded (collapsed by default).
@Riverpod(keepAlive: true)
class PausedExpanded extends _$PausedExpanded {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Selected subscription in the multi-pane layout.
@Riverpod(keepAlive: true)
class SelectedSubscription extends _$SelectedSubscription {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

/// Pull-to-refresh / ⌘R (docs/design/04 §1): cloud sync plus a read of
/// every connected account, at most 3 at a time, saving what was read.
/// Accounts on a subscription link or API key are also retried after a failed
/// read. Fields the user edited keep their value (§6); the account card asks
/// about those.
Future<RefreshResult> refreshAll(WidgetRef ref) async {
  final sync = ref.read(syncServiceProvider);
  final reader = ref.read(readerServiceProvider);
  final views = ref.read(homeSubscriptionsProvider).value ?? const [];
  final connected = {
    for (final v in views)
      if (v.account.readStatus == ReadStatus.ok ||
          (v.account.readStatus == ReadStatus.ruleError &&
              supportsDirectSecret(v.platform)))
        v.account.id,
  }.toList();
  final expired = {
    for (final v in views)
      if (v.account.readStatus == ReadStatus.needsLogin) v.account.id,
  };
  Future<bool> update(String accountId) async {
    try {
      final result = await reader.refresh(accountId);
      if (result is ReadNeedsLogin) expired.add(accountId);
      if (result is! ReadOk) return false;
      await reader.applySnapshot(accountId, result.snapshot);
      return true;
    } on Object {
      return false;
    }
  }

  var ok = 0;
  final syncing = sync.syncNow().catchError((Object _) {});
  for (var i = 0; i < connected.length; i += 3) {
    final batch = connected.skip(i).take(3);
    final results = await Future.wait(batch.map(update));
    ok += results.where((updated) => updated).length;
  }
  await syncing;
  return (updated: ok, needsLogin: expired.length);
}
