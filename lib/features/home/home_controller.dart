import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/di.dart';
import '../../data/repositories/sync_state.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/entities/read_status.dart';
import '../../domain/entities/subscription_view.dart';
import '../../domain/value_objects/monthly_total.dart';
import '../../shared/quota_format.dart';
import 'home_scope.dart';

part 'home_controller.g.dart';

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
/// about those. Returns the number of accounts updated.
Future<int> refreshAll(WidgetRef ref) async {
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
  Future<bool> update(String accountId) async {
    try {
      final result = await reader.refresh(accountId);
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
  return ok;
}
