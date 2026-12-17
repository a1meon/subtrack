import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'dto/account_dto.dart';
import 'dto/custom_platform_dto.dart';
import 'dto/subscription_dto.dart';
import 'sync_remote_gateway.dart';

/// Builds the PostgREST `.or(...)` filter string for composite keyset cursor
/// pagination `(updated_at ASC, id ASC)`.
///
/// Timestamps are formatted via `toUtc().toIso8601String()` (`Z`-terminated,
/// never `+00:00`) to avoid `+` URL/filter parsing ambiguity in PostgREST.
/// Returns `null` when [cursor] has no `lastId` (legacy cursor), signaling the
/// caller to fall back to `.gte('updated_at', ts)` so no boundary rows are lost.
String? buildKeysetCursorFilter(SyncCursor cursor) {
  final lastId = cursor.lastId;
  if (lastId == null || lastId.isEmpty) return null;
  final ts = cursor.updatedAt.toUtc().toIso8601String();
  return 'updated_at.gt.$ts,and(updated_at.eq.$ts,id.gt.$lastId)';
}

/// Production [SyncAuthGateway] and [SyncRemoteDataSource] backed by
/// [SupabaseClient] (docs/architecture.md §4, §5).
///
/// Strictly uses soft deletes (`deleted_at` via upsert) and never invokes
/// PostgREST `.delete()` on any synced table.
class SupabaseSyncGateway implements SyncAuthGateway, SyncRemoteDataSource {
  SupabaseSyncGateway(this._client);

  final SupabaseClient _client;

  @override
  SyncAuthSession? get currentSession {
    final user = _client.auth.currentUser;
    if (user == null || user.id.isEmpty) return null;
    return SyncAuthSession(userId: user.id, email: user.email ?? '');
  }

  @override
  Stream<SyncAuthEvent> get authChanges =>
      _client.auth.onAuthStateChange.map((state) {
        final user = state.session?.user;
        if (state.event == AuthChangeEvent.signedOut ||
            user == null ||
            user.id.isEmpty) {
          return const SyncAuthSignedOut();
        }
        return SyncAuthSignedIn(
          SyncAuthSession(userId: user.id, email: user.email ?? ''),
        );
      });

  @override
  Future<void> sendOtp(String email) =>
      _client.auth.signInWithOtp(email: email, shouldCreateUser: true);

  @override
  Future<SyncAuthSession> verifyOtp(String email, String code) async {
    final response = await _client.auth.verifyOTP(
      email: email,
      token: code,
      type: OtpType.email,
    );
    final user = response.user ?? _client.auth.currentUser;
    if (user == null || user.id.isEmpty) {
      throw const SyncRemoteException(
        kind: SyncFailureKind.authExpired,
        message: 'OTP verification did not return a user session',
      );
    }
    return SyncAuthSession(
      userId: user.id,
      email: (user.email != null && user.email!.isNotEmpty)
          ? user.email!
          : email,
    );
  }

  @override
  Future<void> signOut() => _client.auth.signOut(scope: SignOutScope.local);

  @override
  Future<List<CustomPlatformDto>> upsertCustomPlatforms(
    List<CustomPlatformDto> items,
  ) async {
    if (items.isEmpty) return const [];
    final rows = await _client
        .from(SyncTable.customPlatforms.remoteName)
        .upsert([for (final i in items) i.toRemoteJson()], onConflict: 'id')
        .select();
    return [for (final r in rows) CustomPlatformDto.fromRemoteJson(r)];
  }

  @override
  Future<List<AccountDto>> upsertAccounts(List<AccountDto> items) async {
    if (items.isEmpty) return const [];
    final rows = await _client.from(SyncTable.accounts.remoteName).upsert([
      for (final i in items) i.toRemoteJson(),
    ], onConflict: 'id').select();
    return [for (final r in rows) AccountDto.fromRemoteJson(r)];
  }

  @override
  Future<List<SubscriptionDto>> upsertSubscriptions(
    List<SubscriptionDto> items,
  ) async {
    if (items.isEmpty) return const [];
    final rows = await _client.from(SyncTable.subscriptions.remoteName).upsert([
      for (final i in items) i.toRemoteJson(),
    ], onConflict: 'id').select();
    return [for (final r in rows) SubscriptionDto.fromRemoteJson(r)];
  }

  @override
  Future<List<CustomPlatformDto>> fetchCustomPlatforms({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) async {
    final rows = await _fetchTable(
      table: SyncTable.customPlatforms,
      userId: userId,
      after: after,
      limit: limit,
    );
    return [for (final r in rows) CustomPlatformDto.fromRemoteJson(r)];
  }

  @override
  Future<List<AccountDto>> fetchAccounts({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) async {
    final rows = await _fetchTable(
      table: SyncTable.accounts,
      userId: userId,
      after: after,
      limit: limit,
    );
    return [for (final r in rows) AccountDto.fromRemoteJson(r)];
  }

  @override
  Future<List<SubscriptionDto>> fetchSubscriptions({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) async {
    final rows = await _fetchTable(
      table: SyncTable.subscriptions,
      userId: userId,
      after: after,
      limit: limit,
    );
    return [for (final r in rows) SubscriptionDto.fromRemoteJson(r)];
  }

  Future<List<Map<String, dynamic>>> _fetchTable({
    required SyncTable table,
    required String userId,
    required SyncCursor? after,
    required int limit,
  }) async {
    var query = _client.from(table.remoteName).select().eq('user_id', userId);
    if (after != null) {
      final orFilter = buildKeysetCursorFilter(after);
      if (orFilter != null) {
        query = query.or(orFilter);
      } else {
        query = query.gte(
          'updated_at',
          after.updatedAt.toUtc().toIso8601String(),
        );
      }
    }
    return query
        .order('updated_at', ascending: true)
        .order('id', ascending: true)
        .limit(limit);
  }

  @override
  SyncRealtimeSubscription subscribeChanges({
    required String userId,
    required void Function(SyncTable table) onChange,
  }) {
    final channel = _client.channel('sync:$userId');
    for (final table in SyncTable.values) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table.remoteName,
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: userId,
        ),
        callback: (_) => onChange(table),
      );
    }
    channel.subscribe();
    return _SupabaseRealtimeSubscription(_client, channel);
  }
}

class _SupabaseRealtimeSubscription implements SyncRealtimeSubscription {
  _SupabaseRealtimeSubscription(this._client, this._channel);

  final SupabaseClient _client;
  final RealtimeChannel _channel;
  bool _cancelled = false;

  @override
  Future<void> cancel() async {
    if (_cancelled) return;
    _cancelled = true;
    await _client.removeChannel(_channel);
  }
}
