import '../../../domain/entities/data_source.dart';
import '../../../domain/entities/platform_category.dart';
import '../../../domain/entities/subscription.dart';
import '../../../domain/entities/subscription_category.dart';
import '../../../domain/entities/subscription_draft.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/services/due_date.dart';
import '../../../domain/value_objects/local_date.dart';
import '../subscription_repository.dart';
import 'fake_rules.dart';
import 'in_memory_store.dart';

/// Fake [SubscriptionRepository] for front-end development.
class InMemorySubscriptionRepository implements SubscriptionRepository {
  InMemorySubscriptionRepository(this._store);

  final InMemoryStore _store;

  @override
  Stream<List<SubscriptionView>> watchHome() => _store.watch(_homeViews);

  @override
  Stream<SubscriptionView?> watch(String id) => _store.watch(() {
    for (final v in _homeViews()) {
      if (v.subscription.id == id) return v;
    }
    return null;
  });

  @override
  Future<Subscription> upsert(SubscriptionDraft draft) async {
    final existing = draft.id == null
        ? null
        : _store.subscriptions.where((s) => s.id == draft.id).firstOrNull;
    final subscription = Subscription(
      id: draft.id ?? _store.uuid.v4(),
      userId: existing?.userId,
      accountId: draft.accountId,
      planName: draft.planName,
      priceMinor: draft.priceMinor,
      currency: draft.currency,
      cycle: draft.cycle,
      anchorDate: draft.anchorDate,
      nextDueDate:
          draft.nextDueDate ??
          nextDue(draft.anchorDate, draft.cycle, _store.clock.today()),
      autoRenew: draft.autoRenew,
      status: draft.status,
      source: existing?.source ?? DataSource.manual,
      isBundled: draft.isBundled,
      bundledWith: draft.bundledWith,
      noExpiry: draft.noExpiry,
      quotaUnit: draft.quotaUnit,
      quotaUsed: draft.quotaUsed,
      quotaTotal: draft.quotaTotal,
      quotaCurrency: draft.quotaCurrency,
      manualFields: SubscriptionCategory.merge(
        existing?.manualFields ??
            _store.initialSubscriptionFields(draft.accountId),
        draft.editedFields,
      ),
      reminderOffsets: draft.reminderOffsets,
      note: draft.note,
      localUpdatedAt: _store.clock.now(),
      serverUpdatedAt: existing?.serverUpdatedAt,
    );
    _store.subscriptions
      ..removeWhere((s) => s.id == subscription.id)
      ..add(subscription);
    _store.notify();
    return subscription;
  }

  @override
  Future<void> setCategory(String id, PlatformCategory category) async {
    final s = _find(id);
    _replace(
      s.copyWith(
        manualFields: SubscriptionCategory.merge(s.manualFields, {
          SubscriptionCategory.tag(category),
        }),
        localUpdatedAt: _store.clock.now(),
      ),
    );
  }

  @override
  Future<void> delete(String id) async {
    _store.subscriptions.removeWhere((s) => s.id == id);
    _store.notify();
  }

  @override
  Future<LocalDate> renewOnePeriod(String id) async {
    final s = _find(id);
    _replace(
      s.copyWith(
        nextDueDate: advanceOnePeriod(s.anchorDate, s.cycle, s.nextDueDate),
        manualFields: {...s.manualFields, 'nextDueDate'},
        localUpdatedAt: _store.clock.now(),
      ),
    );
    return s.nextDueDate;
  }

  @override
  Future<void> setNextDueDate(String id, LocalDate due) async {
    final s = _find(id);
    _replace(
      s.copyWith(
        nextDueDate: due,
        manualFields: {...s.manualFields, 'nextDueDate'},
        localUpdatedAt: _store.clock.now(),
      ),
    );
  }

  Subscription _find(String id) {
    final s = _store.subscriptions
        .where((s) => s.id == id && s.deletedAt == null)
        .firstOrNull;
    if (s == null) throw ArgumentError.value(id, 'id', 'not found');
    return s;
  }

  void _replace(Subscription s) {
    final i = _store.subscriptions.indexWhere((e) => e.id == s.id);
    _store.subscriptions[i] = s;
    _store.notify();
  }

  List<SubscriptionView> _homeViews() {
    final today = _store.clock.today();
    final views = <SubscriptionView>[];
    for (final s in _store.subscriptions) {
      if (s.deletedAt != null) continue;
      final account = _store.accounts
          .where((a) => a.id == s.accountId)
          .firstOrNull;
      if (account == null) continue;
      final platform = _store.platforms
          .where((p) => p.id == account.platformId)
          .firstOrNull;
      if (platform == null) continue;
      final daysLeft = today.daysUntil(s.nextDueDate);
      views.add(
        SubscriptionView(
          subscription: s,
          platform: platform,
          account: account,
          daysLeft: daysLeft,
          alertLevel: fakeAlertLevel(s, daysLeft),
          monthlyCostMinor: fakeMonthlyCostMinor(s),
        ),
      );
    }
    views.sort(
      (a, b) =>
          a.subscription.nextDueDate.compareTo(b.subscription.nextDueDate),
    );
    return views;
  }
}
