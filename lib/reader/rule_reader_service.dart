import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../data/local/app_database.dart';
import '../data/local/row_mappers.dart';
import '../data/repositories/reader_service.dart';
import '../domain/entities/account.dart';
import '../domain/entities/data_source.dart';
import '../domain/entities/field_conflict.dart';
import '../domain/entities/login_spec.dart';
import '../domain/entities/read_result.dart';
import '../domain/entities/read_status.dart';
import '../domain/entities/subscription.dart';
import '../domain/entities/subscription_snapshot.dart';
import '../domain/entities/subscription_status.dart';
import '../domain/services/clock.dart';
import '../domain/value_objects/billing_cycle.dart';
import '../domain/value_objects/local_date.dart';
import '../domain/value_objects/money.dart';
import '../shared/app_logger.dart';
import 'reader_adapter.dart';
import 'rule_engine/rule_based_reader_adapter.dart';
import 'rule_engine/step_executor.dart';
import 'rule_store.dart';

/// Production [ReaderService] (docs/architecture.md §6, §13).
///
/// Resolves per-platform adapters from [RuleStore] (with optional Dart
/// overrides via [customAdapters]), executes reads via [StepExecutor],
/// updates local-only account read status without marking accounts dirty for
/// cloud sync, and merges snapshots while preserving `manualFields`.
class RuleReaderService implements ReaderService {
  RuleReaderService({
    required this._db,
    required this._ruleStore,
    required this._stepExecutor,
    required this._clock,
    Map<String, ReaderAdapter> customAdapters = const {},
    this._uuid = const Uuid(),
  }) : _customAdapters = Map.unmodifiable(customAdapters);

  final AppDatabase _db;
  final RuleStore _ruleStore;
  final StepExecutor _stepExecutor;
  final Clock _clock;
  final Map<String, ReaderAdapter> _customAdapters;
  final Uuid _uuid;

  /// Pending unresolved conflicts keyed by `(subscriptionId, field)`.
  final Map<(String, String), _PendingConflict> _pendingConflicts = {};

  @override
  Future<LoginSpec> prepareLogin(String accountId) async {
    final account = await _requireAccount(accountId);
    final adapter = await _adapterFor(account.platformId);
    if (adapter == null) {
      throw UnsupportedError(
        'No reader rule available for platform ${account.platformId}',
      );
    }
    return adapter.loginSpec(account);
  }

  @override
  Future<void> logout(String accountId) async {
    final account = await _findAccount(accountId);
    if (account == null) return;
    final adapter = await _adapterFor(account.platformId);
    if (adapter != null) {
      await adapter.logout(account);
    } else {
      await _stepExecutor.clear(account.sessionKey);
    }
    // Local-only columns: do not mark `dirty` or change `localUpdatedAt`.
    await (_db.update(
      _db.accounts,
    )..where((t) => t.id.equals(account.id))).write(
      const AccountsCompanion(
        readStatus: Value(ReadStatus.never),
        lastReadAt: Value(null),
      ),
    );
  }

  @override
  Future<ReadResult> refresh(String accountId) async {
    final account = await _findAccount(accountId);
    if (account == null) return const ReadResult.unsupported();

    final adapter = await _adapterFor(account.platformId);
    if (adapter == null) {
      await _updateAccountReadState(account.id, ReadStatus.unsupported);
      return const ReadResult.unsupported();
    }

    final result = await adapter.read(account);
    switch (result) {
      case ReadOk():
      case ReadNoSubscription():
        await _updateAccountReadState(
          account.id,
          ReadStatus.ok,
          lastReadAt: _clock.now().toUtc(),
        );
      case ReadNeedsLogin():
        await _updateAccountReadState(account.id, ReadStatus.needsLogin);
      case ReadRuleError():
        await _updateAccountReadState(account.id, ReadStatus.ruleError);
      case ReadUnsupported():
        await _updateAccountReadState(account.id, ReadStatus.unsupported);
    }
    return result;
  }

  @override
  Future<List<FieldConflict>> applySnapshot(
    String accountId,
    SubscriptionSnapshot s,
  ) async {
    final account = await _requireAccount(accountId);
    final validPrice = _hasValidPricePair(s.priceMinor, s.currency);
    final readPrice = validPrice ? s.priceMinor : null;
    final readCurrency = validPrice ? s.currency : null;

    return _db.transaction(() async {
      final existing = await _findPrimarySubscription(accountId);
      if (existing == null) {
        final due = s.nextDueDate;
        if (due == null) {
          appLogger.i(
            'Skipping initial snapshot insert for account ${account.id}: '
            'nextDueDate was not extracted',
          );
          return const <FieldConflict>[];
        }
        final created = Subscription(
          id: _uuid.v4(),
          userId: account.userId,
          accountId: account.id,
          planName: s.planName ?? '',
          priceMinor: readPrice,
          currency: readCurrency,
          cycle: BillingCycle.monthly,
          anchorDate: due,
          nextDueDate: due,
          autoRenew: s.autoRenew ?? true,
          status: SubscriptionStatus.active,
          source: DataSource.webReader,
          localUpdatedAt: _clock.now().toUtc(),
        );
        await _db
            .into(_db.subscriptions)
            .insertOnConflictUpdate(created.toCompanion());
        return const <FieldConflict>[];
      }

      _clearPendingFor(existing.id);

      var updated = existing;
      var changed = false;
      final conflicts = <FieldConflict>[];

      void mergeField<T>({
        required String name,
        required T? readValue,
        required T? currentValue,
        required Subscription Function(Subscription sub, T val) apply,
        Object? conflictCurrentValue,
        Object? conflictReadValue,
        int? pairedPriceMinor,
        String? pairedCurrency,
      }) {
        if (readValue == null || readValue == currentValue) return;
        if (existing.manualFields.contains(name)) {
          final conflict = FieldConflict(
            subscriptionId: existing.id,
            field: name,
            currentValue: conflictCurrentValue ?? currentValue,
            readValue: conflictReadValue ?? readValue,
          );
          conflicts.add(conflict);
          _pendingConflicts[(existing.id, name)] = _PendingConflict(
            conflict: conflict,
            pairedPriceMinor: pairedPriceMinor,
            pairedCurrency: pairedCurrency,
          );
        } else {
          updated = apply(updated, readValue);
          changed = true;
        }
      }

      mergeField<String>(
        name: 'planName',
        readValue: s.planName,
        currentValue: existing.planName,
        apply: (sub, val) => sub.copyWith(planName: val),
      );
      mergeField<LocalDate>(
        name: 'nextDueDate',
        readValue: s.nextDueDate,
        currentValue: existing.nextDueDate,
        apply: (sub, val) => sub.copyWith(nextDueDate: val),
      );
      mergeField<bool>(
        name: 'autoRenew',
        readValue: s.autoRenew,
        currentValue: existing.autoRenew,
        apply: (sub, val) => sub.copyWith(autoRenew: val),
      );

      if (readPrice != null && readCurrency != null) {
        final readMoney = Money(priceMinor: readPrice, currency: readCurrency);
        if (existing.priceMinor == null || existing.currency == null) {
          // Existing price is unknown: both priceMinor and currency must be
          // set together so the DB CHECK constraint always holds.
          final priceManual = existing.manualFields.contains('priceMinor');
          final currencyManual = existing.manualFields.contains('currency');
          if (!priceManual && !currencyManual) {
            updated = updated.copyWith(
              priceMinor: readPrice,
              currency: readCurrency,
            );
            changed = true;
          } else {
            if (priceManual) {
              mergeField<int>(
                name: 'priceMinor',
                readValue: readPrice,
                currentValue: existing.priceMinor,
                conflictCurrentValue: existing.price,
                conflictReadValue: readMoney,
                apply: (sub, val) =>
                    sub.copyWith(priceMinor: val, currency: readCurrency),
                pairedCurrency: readCurrency,
              );
            }
            if (currencyManual) {
              mergeField<String>(
                name: 'currency',
                readValue: readCurrency,
                currentValue: existing.currency,
                apply: (sub, val) =>
                    sub.copyWith(priceMinor: readPrice, currency: val),
                pairedPriceMinor: readPrice,
              );
            }
          }
        } else {
          mergeField<int>(
            name: 'priceMinor',
            readValue: readPrice,
            currentValue: existing.priceMinor,
            conflictCurrentValue: existing.price,
            conflictReadValue: readMoney,
            apply: (sub, val) => sub.copyWith(priceMinor: val),
          );
          mergeField<String>(
            name: 'currency',
            readValue: readCurrency,
            currentValue: existing.currency,
            apply: (sub, val) => sub.copyWith(currency: val),
          );
        }
      }

      if (changed) {
        await _db
            .into(_db.subscriptions)
            .insertOnConflictUpdate(
              updated
                  .copyWith(localUpdatedAt: _clock.now().toUtc())
                  .toCompanion(),
            );
      }

      return List.unmodifiable(conflicts);
    });
  }

  @override
  Future<void> resolveConflict(
    String subscriptionId,
    String field, {
    required bool useRead,
  }) async {
    final pending = _pendingConflicts.remove((subscriptionId, field));
    if (!useRead || pending == null) return;

    await _db.transaction(() async {
      final row =
          await (_db.select(_db.subscriptions)..where(
                (t) => t.id.equals(subscriptionId) & t.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (row == null) return;
      final sub = row.toEntity();
      final nextManual = {...sub.manualFields}..remove(field);
      final readValue = pending.conflict.readValue;

      Subscription? updated;
      switch (field) {
        case 'planName':
          if (readValue is String) {
            updated = sub.copyWith(planName: readValue);
          }
        case 'nextDueDate':
          if (readValue is LocalDate) {
            updated = sub.copyWith(nextDueDate: readValue);
          }
        case 'autoRenew':
          if (readValue is bool) {
            updated = sub.copyWith(autoRenew: readValue);
          }
        case 'priceMinor':
          final priceMinor = switch (readValue) {
            int v => v,
            Money m => m.priceMinor,
            _ => null,
          };
          if (priceMinor != null && priceMinor >= 0) {
            final currency =
                sub.currency ??
                (readValue is Money ? readValue.currency : null) ??
                pending.pairedCurrency;
            if (currency != null && currency.length == 3) {
              updated = sub.copyWith(
                priceMinor: priceMinor,
                currency: currency,
              );
            }
          }
        case 'currency':
          if (readValue is String && readValue.length == 3) {
            final price = sub.priceMinor ?? pending.pairedPriceMinor;
            if (price != null && price >= 0) {
              updated = sub.copyWith(priceMinor: price, currency: readValue);
            }
          }
      }

      if (updated == null) return;
      await _db
          .into(_db.subscriptions)
          .insertOnConflictUpdate(
            updated
                .copyWith(
                  manualFields: nextManual,
                  localUpdatedAt: _clock.now().toUtc(),
                )
                .toCompanion(),
          );
    });
  }

  Future<ReaderAdapter?> _adapterFor(String platformId) async {
    final custom = _customAdapters[platformId];
    if (custom != null) return custom;
    final rule = await _ruleStore.getRule(platformId);
    if (rule == null) return null;
    return RuleBasedReaderAdapter(rule: rule, executor: _stepExecutor);
  }

  Future<Account?> _findAccount(String accountId) async {
    final row =
        await (_db.select(_db.accounts)
              ..where((t) => t.id.equals(accountId) & t.deletedAt.isNull()))
            .getSingleOrNull();
    return row?.toEntity();
  }

  Future<Account> _requireAccount(String accountId) async {
    final account = await _findAccount(accountId);
    if (account == null) {
      throw ArgumentError.value(accountId, 'accountId', 'not found');
    }
    return account;
  }

  Future<Subscription?> _findPrimarySubscription(String accountId) async {
    final rows =
        await (_db.select(_db.subscriptions)
              ..where(
                (t) => t.accountId.equals(accountId) & t.deletedAt.isNull(),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.localUpdatedAt)]))
            .get();
    if (rows.isEmpty) return null;
    for (final row in rows) {
      if (row.source == DataSource.webReader) return row.toEntity();
    }
    return rows.first.toEntity();
  }

  /// Updates local-only status fields on `accounts`; never marks `dirty`.
  Future<void> _updateAccountReadState(
    String accountId,
    ReadStatus status, {
    DateTime? lastReadAt,
  }) => (_db.update(_db.accounts)..where((t) => t.id.equals(accountId))).write(
    AccountsCompanion(
      readStatus: Value(status),
      lastReadAt: lastReadAt == null ? const Value.absent() : Value(lastReadAt),
    ),
  );

  void _clearPendingFor(String subscriptionId) {
    _pendingConflicts.removeWhere((key, _) => key.$1 == subscriptionId);
  }

  static bool _hasValidPricePair(int? priceMinor, String? currency) =>
      priceMinor != null &&
      priceMinor >= 0 &&
      currency != null &&
      currency.length == 3;
}

class _PendingConflict {
  const _PendingConflict({
    required this.conflict,
    this.pairedPriceMinor,
    this.pairedCurrency,
  });

  final FieldConflict conflict;
  final int? pairedPriceMinor;
  final String? pairedCurrency;
}
