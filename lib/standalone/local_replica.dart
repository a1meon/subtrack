import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../data/remote/dto/account_dto.dart';
import '../data/remote/dto/custom_platform_dto.dart';
import '../data/remote/dto/subscription_dto.dart';
import '../data/remote/sync_remote_gateway.dart';

/// Own schema, file and executor, independent of production migrations.
class _ReplicaStore extends GeneratedDatabase {
  _ReplicaStore(super.executor);
  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
}

/// A separate local file plays the server in the isolated iPhone build.
/// Persist only the same whitelisted DTO payloads as the network adapter.
/// No session keys, code verification, device settings or network client.
class LocalReplica implements SyncRemoteDataSource {
  LocalReplica(QueryExecutor executor) : _store = _ReplicaStore(executor);
  final _ReplicaStore _store;
  final offline = ValueNotifier(false);
  final _changes = StreamController<SyncTable>.broadcast();

  bool _ready = false;
  Future<void> _initialize() async {
    if (_ready) return;
    await _store.customStatement('''
      CREATE TABLE IF NOT EXISTS replica (
        scope TEXT NOT NULL, owner TEXT NOT NULL, id TEXT NOT NULL,
        stamp INTEGER NOT NULL, payload TEXT NOT NULL,
        PRIMARY KEY (scope, owner, id)
      )''');
    await _store.customStatement('''
      CREATE INDEX IF NOT EXISTS replica_cursor ON replica(scope,owner,stamp,id)
    ''');
    _ready = true;
  }

  void _check(String user) {
    if (user != DemoIdentity.user.userId) {
      throw const SyncRemoteException(
        kind: SyncFailureKind.authExpired,
        message: 'Not a demo user',
      );
    }
    if (offline.value) {
      throw const SyncRemoteException(
        kind: SyncFailureKind.offline,
        message: 'Offline simulation',
      );
    }
  }

  Future<List<T>> _push<T>(
    SyncTable table,
    List<Map<String, Object?>> rows,
    T Function(Map<String, Object?>) decode,
  ) async {
    if (rows.isEmpty) return [];
    await _initialize();
    final confirmed = await _store.transaction(() async {
      final previous =
          (await _store
                  .customSelect(
                    'SELECT coalesce(max(stamp), 0) AS last FROM replica',
                  )
                  .getSingle())
              .read<int>('last');
      final wall = DateTime.now().microsecondsSinceEpoch;
      final stamp = wall > previous ? wall : previous + 1;
      final updated = DateTime.fromMicrosecondsSinceEpoch(
        stamp,
        isUtc: true,
      ).toIso8601String();
      final result = <T>[];
      for (final row in rows) {
        final user = row['user_id']! as String;
        _check(user);
        final json = jsonEncode({...row, 'updated_at': updated});
        await _store.customStatement(
          '''
          INSERT INTO replica(scope,owner,id,stamp,payload) VALUES(?,?,?,?,?)
          ON CONFLICT(scope,owner,id) DO UPDATE SET stamp=excluded.stamp,payload=excluded.payload
        ''',
          [table.remoteName, user, row['id'], stamp, json],
        );
        result.add(decode(jsonDecode(json) as Map<String, Object?>));
      }
      return result;
    });
    if (!_changes.isClosed) _changes.add(table);
    return confirmed;
  }

  Future<List<T>> _pull<T>(
    SyncTable table,
    String user,
    SyncCursor? cursor,
    int limit,
    T Function(Map<String, Object?>) decode,
  ) async {
    _check(user);
    await _initialize();
    final stamp = cursor?.updatedAt.microsecondsSinceEpoch ?? -1;
    final rows = await _store
        .customSelect(
          '''
      SELECT payload FROM replica WHERE scope=? AND owner=?
      AND (stamp>? OR (stamp=? AND id>?)) ORDER BY stamp,id LIMIT ?
    ''',
          variables: [
            Variable.withString(table.remoteName),
            Variable.withString(user),
            Variable.withInt(stamp),
            Variable.withInt(stamp),
            Variable.withString(cursor?.lastId ?? ''),
            Variable.withInt(limit),
          ],
        )
        .get();
    return [
      for (final row in rows)
        decode(jsonDecode(row.read<String>('payload')) as Map<String, Object?>),
    ];
  }

  @override
  Future<List<AccountDto>> upsertAccounts(List<AccountDto> items) => _push(
    SyncTable.accounts,
    [for (final i in items) i.toRemoteJson()],
    AccountDto.fromRemoteJson,
  );
  @override
  Future<List<SubscriptionDto>> upsertSubscriptions(
    List<SubscriptionDto> items,
  ) => _push(SyncTable.subscriptions, [
    for (final i in items) i.toRemoteJson(),
  ], SubscriptionDto.fromRemoteJson);
  @override
  Future<List<CustomPlatformDto>> upsertCustomPlatforms(
    List<CustomPlatformDto> items,
  ) => _push(SyncTable.customPlatforms, [
    for (final i in items) i.toRemoteJson(),
  ], CustomPlatformDto.fromRemoteJson);

  @override
  Future<List<AccountDto>> fetchAccounts({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) => _pull(
    SyncTable.accounts,
    userId,
    after,
    limit,
    AccountDto.fromRemoteJson,
  );
  @override
  Future<List<SubscriptionDto>> fetchSubscriptions({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) => _pull(
    SyncTable.subscriptions,
    userId,
    after,
    limit,
    SubscriptionDto.fromRemoteJson,
  );
  @override
  Future<List<CustomPlatformDto>> fetchCustomPlatforms({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) => _pull(
    SyncTable.customPlatforms,
    userId,
    after,
    limit,
    CustomPlatformDto.fromRemoteJson,
  );

  @override
  SyncRealtimeSubscription subscribeChanges({
    required String userId,
    required void Function(SyncTable table) onChange,
  }) => _Listener(
    _changes.stream
        .where((_) => userId == DemoIdentity.user.userId && !offline.value)
        .listen(onChange),
  );

  Future<void> close() async {
    await _changes.close();
    offline.dispose();
    await _store.close();
  }
}

class _Listener implements SyncRealtimeSubscription {
  _Listener(this._subscription);
  final StreamSubscription<SyncTable> _subscription;
  @override
  Future<void> cancel() => _subscription.cancel();
}

/// Deliberately ephemeral. A cold start never resumes an authenticated session.
class DemoIdentity implements SyncAuthGateway {
  static const user = SyncAuthSession(
    userId: 'local-preview',
    email: 'demo@example.invalid',
  );
  bool _connected = false;
  void connect() => _connected = true;
  @override
  SyncAuthSession? get currentSession => _connected ? user : null;
  @override
  Stream<SyncAuthEvent> get authChanges => const Stream.empty();
  @override
  Future<void> signOut() async => _connected = false;
  @override
  Future<void> sendOtp(String email) async =>
      throw UnsupportedError('Offline test');
  @override
  Future<SyncAuthSession> verifyOtp(String email, String code) async =>
      throw UnsupportedError('Offline test');
  @override
  Future<SyncAuthSession> completeAuthCallback(
    String rawUrl, {
    String? email,
  }) async => throw UnsupportedError('Offline test');
}
