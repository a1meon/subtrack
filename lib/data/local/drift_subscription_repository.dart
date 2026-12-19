import 'dart:async';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/account.dart';
import '../../domain/entities/data_source.dart';
import '../../domain/entities/platform.dart';
import '../../domain/entities/platform_category.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/entities/subscription_category.dart';
import '../../domain/entities/subscription_draft.dart';
import '../../domain/entities/subscription_view.dart';
import '../../domain/services/alert_level_rules.dart';
import '../../domain/services/clock.dart';
import '../../domain/services/cost_summary.dart';
import '../../domain/services/draft_validation.dart';
import '../../domain/services/draft_validation_exception.dart';
import '../../domain/services/due_date.dart';
import '../../domain/value_objects/alert_thresholds.dart';
import '../../domain/value_objects/local_date.dart';
import '../../reminders/device_time_zone.dart';
import '../../shared/combine_latest.dart';
import '../repositories/platform_repository.dart';
import '../repositories/subscription_repository.dart';
import 'app_database.dart';
import 'row_mappers.dart';
import 'today_stream.dart';

/// [SubscriptionRepository] on drift.
///
/// Views are recomputed on every table change, platform catalog change and
/// local midnight (days left / alert level move with the calendar).
class DriftSubscriptionRepository implements SubscriptionRepository {
  DriftSubscriptionRepository({
    required this._db,
    required this._platforms,
    required this._clock,
    this._timeZone,
    this._thresholds = const AlertThresholds(),
    this._today,
    this._uuid = const Uuid(),
  });

  final AppDatabase _db;
  final PlatformRepository _platforms;
  final Clock _clock;
  final DeviceTimeZone? _timeZone;
  final AlertThresholds _thresholds;

  /// Source of "today" changes; defaults to [watchToday].
  final Stream<LocalDate> Function()? _today;
  final Uuid _uuid;

  /// Deleted rows are purged locally after this long (§5).
  static const purgeAfter = Duration(days: 30);

  LocalDate _todayDate() {
    final zone = _timeZone?.current;
    if (zone == null) return _clock.today();
    return LocalDate.fromDateTime(zone.wallClock(_clock.now()));
  }

  @override
  Stream<List<SubscriptionView>> watchHome() => combineLatest3(
    _watchJoined(),
    _platforms.watchAll(),
    _today?.call() ?? watchToday(_clock, timeZone: _timeZone),
    _buildViews,
  );

  @override
  Stream<SubscriptionView?> watch(String id) => watchHome().map((views) {
    for (final v in views) {
      if (v.subscription.id == id) return v;
    }
    return null;
  }).distinct();

  /// Non-deleted subscriptions of non-deleted accounts.
  Stream<List<Subscription>> watchActive() =>
      _watchJoined().map((pairs) => [for (final (s, _) in pairs) s]);

  @override
  Future<Subscription> upsert(SubscriptionDraft draft) async {
    final problems = validateDraft(draft);
    if (problems.isNotEmpty) throw DraftValidationException(problems);
    return _db.transaction(() async {
      final account =
          await (_db.select(_db.accounts)..where(
                (t) => t.id.equals(draft.accountId) & t.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (account == null) {
        throw ArgumentError.value(draft.accountId, 'accountId', 'not found');
      }
      final existing = draft.id == null ? null : await _find(draft.id!);
      final subscription = Subscription(
        id: draft.id ?? _uuid.v4(),
        userId: existing?.userId ?? account.userId,
        accountId: draft.accountId,
        planName: draft.planName,
        priceMinor: draft.priceMinor,
        currency: draft.currency,
        cycle: draft.cycle,
        anchorDate: draft.anchorDate,
        nextDueDate:
            draft.nextDueDate ??
            nextDue(draft.anchorDate, draft.cycle, _todayDate()),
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
              await initialSubscriptionFields(_db, account.platformId),
          draft.editedFields,
        ),
        reminderOffsets: draft.reminderOffsets,
        note: draft.note,
        localUpdatedAt: _clock.now().toUtc(),
        serverUpdatedAt: existing?.serverUpdatedAt,
      );
      await _db
          .into(_db.subscriptions)
          .insertOnConflictUpdate(subscription.toCompanion());
      return subscription;
    });
  }

  @override
  Future<void> setCategory(String id, PlatformCategory category) =>
      _db.transaction(() async {
        final s = await _require(id);
        await (_db.update(
          _db.subscriptions,
        )..where((t) => t.id.equals(id))).write(
          SubscriptionsCompanion(
            manualFields: Value(
              SubscriptionCategory.merge(s.manualFields, {
                SubscriptionCategory.tag(category),
              }),
            ),
            dirty: const Value(true),
            localUpdatedAt: Value(_clock.now().toUtc()),
          ),
        );
      });

  @override
  Future<void> delete(String id) async {
    final now = _clock.now().toUtc();
    await (_db.update(
      _db.subscriptions,
    )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).write(
      SubscriptionsCompanion(
        deletedAt: Value(now),
        localUpdatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  }

  /// "续费一期" (swipe / notification action, §3.2, §13): pushes
  /// `nextDueDate` one period forward and records it in `manualFields`;
  /// works with unknown prices. Returns the due date before renewal, for
  /// "撤销" via [setNextDueDate]. Throws [ArgumentError] when [id] does not
  /// exist.
  @override
  Future<LocalDate> renewOnePeriod(String id) => _db.transaction(() async {
    final s = await _require(id);
    await _write(
      s.copyWith(
        nextDueDate: advanceOnePeriod(s.anchorDate, s.cycle, s.nextDueDate),
        manualFields: {...s.manualFields, 'nextDueDate'},
        localUpdatedAt: _clock.now().toUtc(),
      ),
    );
    return s.nextDueDate;
  });

  /// Sets only the due date (undo of a renewal, §13) and records
  /// `nextDueDate` in `manualFields`. Throws [ArgumentError] when [id]
  /// does not exist.
  @override
  Future<void> setNextDueDate(String id, LocalDate due) =>
      _db.transaction(() async {
        final s = await _require(id);
        await _write(
          s.copyWith(
            nextDueDate: due,
            manualFields: {...s.manualFields, 'nextDueDate'},
            localUpdatedAt: _clock.now().toUtc(),
          ),
        );
      });

  Future<Subscription> _require(String id) async {
    final s = await _find(id);
    if (s == null) throw ArgumentError.value(id, 'id', 'no such subscription');
    return s;
  }

  Future<void> _write(Subscription s) =>
      _db.into(_db.subscriptions).insertOnConflictUpdate(s.toCompanion());

  /// Applies the automatic roll-over (§3.2) to every subscription; call on
  /// app start, on resume and after background refresh. Returns how many
  /// rows changed.
  Future<int> rollOverdue() => _db.transaction(() async {
    final today = _todayDate();
    final rows =
        await (_db.select(_db.subscriptions)..where(
              (t) =>
                  t.deletedAt.isNull() &
                  t.nextDueDate.isSmallerThanValue(today.toString()),
            ))
            .get();
    var changed = 0;
    for (final row in rows) {
      final s = row.toEntity();
      final rolled = rollOver(s, today);
      if (identical(rolled, s)) continue;
      await _db
          .into(_db.subscriptions)
          .insertOnConflictUpdate(
            rolled.copyWith(localUpdatedAt: _clock.now().toUtc()).toCompanion(),
          );
      changed++;
    }
    return changed;
  });

  /// Physically removes rows soft-deleted more than [purgeAfter] ago that
  /// have nothing left to push (§5). Accounts are purged once none of their
  /// subscriptions remain.
  Future<void> purgeDeleted() => _db.transaction(() async {
    final cutoff = _clock.now().toUtc().subtract(purgeAfter);
    await (_db.delete(_db.subscriptions)..where(
          (t) =>
              t.deletedAt.isSmallerThanValue(cutoff) &
              (t.dirty.equals(false) | t.serverUpdatedAt.isNull()),
        ))
        .go();
    await (_db.delete(_db.accounts)..where(
          (t) =>
              t.deletedAt.isSmallerThanValue(cutoff) &
              (t.dirty.equals(false) | t.serverUpdatedAt.isNull()) &
              notExistsQuery(
                _db.select(_db.subscriptions)
                  ..where((s) => s.accountId.equalsExp(t.id)),
              ),
        ))
        .go();
  });

  Future<Subscription?> _find(String id) async {
    final row = await (_db.select(
      _db.subscriptions,
    )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();
    return row?.toEntity();
  }

  Stream<List<(Subscription, Account)>> _watchJoined() {
    final s = _db.subscriptions;
    final a = _db.accounts;
    final query = _db.select(s).join([
      innerJoin(a, a.id.equalsExp(s.accountId)),
    ])..where(s.deletedAt.isNull() & a.deletedAt.isNull());
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          (r.readTable(s).toEntity(), r.readTable(a).toEntity()),
      ],
    );
  }

  List<SubscriptionView> _buildViews(
    List<(Subscription, Account)> rows,
    List<Platform> platforms,
    LocalDate today,
  ) {
    final byId = {for (final p in platforms) p.id: p};
    final views = [
      for (final (s, account) in rows)
        SubscriptionView(
          subscription: s,
          platform: byId[account.platformId] ?? _unknownPlatform(account),
          account: account,
          daysLeft: daysLeft(s.nextDueDate, today),
          alertLevel: alertLevelFor(s, today, thresholds: _thresholds),
          monthlyCostMinor: monthlyCostOf(s),
        ),
    ];
    views.sort(_homeOrder);
    return List.unmodifiable(views);
  }

  /// Due date ascending; same day by price descending (unknown last), then
  /// id for a stable order (docs/design/04 §1).
  static int _homeOrder(SubscriptionView x, SubscriptionView y) {
    final byDate = x.subscription.nextDueDate.compareTo(
      y.subscription.nextDueDate,
    );
    if (byDate != 0) return byDate;
    final px = x.subscription.priceMinor ?? -1;
    final py = y.subscription.priceMinor ?? -1;
    if (px != py) return py.compareTo(px);
    return x.subscription.id.compareTo(y.subscription.id);
  }

  /// Placeholder when an account points at a platform missing from the
  /// catalog (e.g. a custom platform deleted on another device), so its
  /// subscriptions never silently disappear from the list.
  static Platform _unknownPlatform(Account account) => Platform(
    id: account.platformId,
    name: account.platformId,
    monogram: '?',
    colorLight: '#8A919C',
    colorDark: '#6E7480',
  );
}
