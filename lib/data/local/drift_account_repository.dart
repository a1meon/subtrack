import 'dart:async';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/account.dart';
import '../../domain/entities/read_channel.dart';
import '../../domain/services/clock.dart';
import '../../shared/app_logger.dart';
import '../repositories/account_repository.dart';
import '../repositories/direct_secret_vault.dart';
import 'app_database.dart';
import 'row_mappers.dart';
import 'session_cleaner.dart';

/// [AccountRepository] on drift.
///
/// Labels are unique per platform among non-deleted accounts (§3.2); a
/// duplicate throws [ArgumentError] like the in-memory fake.
class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository({
    required this._db,
    required this._sessionCleaner,
    required this._clock,
    this._directSecretVault,
    this._uuid = const Uuid(),
  });

  final AppDatabase _db;
  final SessionCleaner _sessionCleaner;
  final Clock _clock;
  final DirectSecretVault? _directSecretVault;
  final Uuid _uuid;

  @override
  Stream<List<Account>> watchByPlatform(String platformId) {
    final query = _db.select(_db.accounts)
      ..where((t) => t.platformId.equals(platformId) & t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.label)]);
    return query.watch().map((rows) => [for (final r in rows) r.toEntity()]);
  }

  /// Every non-deleted account (used by reminders and the reader).
  Future<Account?> find(String accountId) async {
    final row =
        await (_db.select(_db.accounts)
              ..where((t) => t.id.equals(accountId) & t.deletedAt.isNull()))
            .getSingleOrNull();
    return row?.toEntity();
  }

  @override
  Future<Account> create({
    required String platformId,
    required String label,
    String? note,
  }) async {
    final trimmed = _checkLabel(label);
    final id = _uuid.v4();
    await _db.transaction(() async {
      await _ensureLabelFree(platformId, trimmed);
      await _db
          .into(_db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: id,
              platformId: platformId,
              label: trimmed,
              note: Value(note),
              sessionKey: _uuid.v4(),
              localUpdatedAt: _clock.now().toUtc(),
            ),
          );
    });
    return (await find(id))!;
  }

  @override
  Future<void> update(Account account) async {
    final trimmed = _checkLabel(account.label);
    await _db.transaction(() async {
      final current = await find(account.id);
      if (current == null) return;
      if (current.label != trimmed) {
        await _ensureLabelFree(current.platformId, trimmed);
      }
      await (_db.update(
        _db.accounts,
      )..where((t) => t.id.equals(account.id))).write(
        AccountsCompanion(
          label: Value(trimmed),
          note: Value(account.note),
          localUpdatedAt: Value(_clock.now().toUtc()),
          dirty: const Value(true),
        ),
      );
    });
  }

  /// Soft-deletes the account and its subscriptions, then clears the
  /// account's on-device web session (§7). A failing clear is logged and
  /// does not undo the delete.
  @override
  Future<void> delete(String accountId) async {
    final account = await find(accountId);
    if (account == null) return;
    final now = _clock.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(
            _db.subscriptions,
          )..where((t) => t.accountId.equals(accountId) & t.deletedAt.isNull()))
          .write(
            SubscriptionsCompanion(
              deletedAt: Value(now),
              localUpdatedAt: Value(now),
              dirty: const Value(true),
            ),
          );
      await (_db.update(
        _db.accounts,
      )..where((t) => t.id.equals(accountId))).write(
        AccountsCompanion(
          deletedAt: Value(now),
          localUpdatedAt: Value(now),
          dirty: const Value(true),
        ),
      );
    });
    try {
      await _sessionCleaner.clear(account.sessionKey);
    } on Object catch (e) {
      // sessionKey is not a secret, but keep the log minimal anyway.
      appLogger.w('Clearing web session of a deleted account failed: $e');
    }
    final vault = _directSecretVault;
    if (vault != null) {
      for (final channel in const [ReadChannel.subUrl, ReadChannel.apiKey]) {
        try {
          await vault.deleteSecret(
            accountId: account.id,
            channel: channel.wireValue,
          );
        } on Object {
          appLogger.w(
            'Clearing direct secret (${channel.wireValue}) of a deleted account failed',
          );
        }
      }
    }
  }

  String _checkLabel(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty || trimmed.length > 60) {
      throw ArgumentError.value(label, 'label', 'must be 1–60 characters');
    }
    return trimmed;
  }

  Future<void> _ensureLabelFree(String platformId, String label) async {
    final clash =
        await (_db.select(_db.accounts)..where(
              (t) =>
                  t.platformId.equals(platformId) &
                  t.label.equals(label) &
                  t.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (clash != null) {
      throw ArgumentError.value(label, 'label', 'already used on $platformId');
    }
  }
}
