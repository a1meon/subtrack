import 'dart:async';

import 'package:subtrack/data/remote/dto/account_dto.dart';
import 'package:subtrack/data/remote/dto/custom_platform_dto.dart';
import 'package:subtrack/data/remote/dto/subscription_dto.dart';
import 'package:subtrack/data/remote/sync_remote_gateway.dart';
import 'package:subtrack/data/repositories/sync_auth_exception.dart';

/// In-memory fake Supabase auth + PostgREST + Realtime server for offline tests.
///
/// Mirrors the constraints in `0001_initial_sync_schema.sql`:
/// - Server-authoritative `updated_at` set monotonically on every upsert.
/// - Partial unique index `accounts_label_unique (user_id, platform_id, label)`
///   where `deleted_at is null`.
/// - Composite FK `subscriptions (account_id, user_id) -> accounts (id, user_id)`.
/// - Deterministic `(updated_at ASC, id ASC)` composite keyset pagination.
class FakeSyncRemote implements SyncAuthGateway, SyncRemoteDataSource {
  FakeSyncRemote({DateTime? serverStart})
    : _serverNow = (serverStart ?? DateTime.utc(2026, 12, 17, 12));

  DateTime _serverNow;
  DateTime nextServerTimestamp() {
    _serverNow = _serverNow.add(const Duration(seconds: 1));
    return _serverNow;
  }

  // Auth state
  SyncAuthSession? _currentSession;
  final _authController = StreamController<SyncAuthEvent>.broadcast();
  final sentOtpEmails = <String>[];
  final verifiedOtps = <(String, String)>[];
  String expectedOtp = '123456';
  String nextVerifiedUserId = 'user-1';
  Object? authError;
  Object? signOutError;

  // Stored remote rows (id -> DTO with serverUpdatedAt)
  final customPlatforms = <String, CustomPlatformDto>{};
  final accounts = <String, AccountDto>{};
  final subscriptions = <String, SubscriptionDto>{};

  // Telemetry for assertions
  final pushOrder = <String>[];
  final pushedPayloads = <Map<String, Object?>>[];
  final fetchCursors = <(SyncTable, SyncCursor?)>[];
  int activeRealtimeSubscriptions = 0;
  final _realtimeListeners = <void Function(SyncTable)>[];

  // Fault & hook injection
  final queuedFailures = <Object>[];
  Object? persistentFailure;
  Future<void> Function()? onBeforeFetchCustomPlatforms;
  Future<void> Function()? onBeforeFetchSubscriptions;
  Future<void> Function()? onBeforePushSubscriptions;

  void setSignedInUser(
    String? userId, {
    String email = 'user@example.com',
    bool emit = false,
  }) {
    _currentSession = userId == null
        ? null
        : SyncAuthSession(userId: userId, email: email);
    if (emit) {
      _authController.add(
        _currentSession == null
            ? const SyncAuthSignedOut()
            : SyncAuthSignedIn(_currentSession!),
      );
    }
  }

  void emitRealtime(SyncTable table) {
    for (final cb in List.of(_realtimeListeners)) {
      cb(table);
    }
  }

  /// Inserts or updates a row directly on the simulated server (e.g. from
  /// another device), assigning [updatedAt] or a fresh server timestamp.
  CustomPlatformDto putRemoteCustomPlatform(
    CustomPlatformDto dto, {
    DateTime? updatedAt,
  }) {
    final stored = dto.copyWith(
      serverUpdatedAt: (updatedAt ?? nextServerTimestamp()).toUtc(),
    );
    customPlatforms[stored.id] = stored;
    return stored;
  }

  AccountDto putRemoteAccount(AccountDto dto, {DateTime? updatedAt}) {
    final stored = dto.copyWith(
      serverUpdatedAt: (updatedAt ?? nextServerTimestamp()).toUtc(),
    );
    accounts[stored.id] = stored;
    return stored;
  }

  SubscriptionDto putRemoteSubscription(
    SubscriptionDto dto, {
    DateTime? updatedAt,
  }) {
    final stored = dto.copyWith(
      serverUpdatedAt: (updatedAt ?? nextServerTimestamp()).toUtc(),
    );
    subscriptions[stored.id] = stored;
    return stored;
  }

  void _maybeFail() {
    if (queuedFailures.isNotEmpty) {
      throw queuedFailures.removeAt(0);
    }
    if (persistentFailure != null) {
      throw persistentFailure!;
    }
  }

  static bool _matchesCursor(DateTime updatedAt, String id, SyncCursor? after) {
    if (after == null) return true;
    final afterTime = after.updatedAt.toUtc();
    final rowTime = updatedAt.toUtc();
    if (after.lastId == null || after.lastId!.isEmpty) {
      // Legacy cursor fallback: >= updated_at.
      return !rowTime.isBefore(afterTime);
    }
    if (rowTime.isAfter(afterTime)) return true;
    if (rowTime.isAtSameMomentAs(afterTime)) {
      return id.compareTo(after.lastId!) > 0;
    }
    return false;
  }

  static int _compareKeyset(
    DateTime aTime,
    String aId,
    DateTime bTime,
    String bId,
  ) {
    final byTime = aTime.toUtc().compareTo(bTime.toUtc());
    if (byTime != 0) return byTime;
    return aId.compareTo(bId);
  }

  @override
  SyncAuthSession? get currentSession => _currentSession;

  @override
  Stream<SyncAuthEvent> get authChanges => _authController.stream;

  @override
  Future<void> sendOtp(String email) async {
    if (authError != null) throw authError!;
    sentOtpEmails.add(email);
  }

  @override
  Future<SyncAuthSession> verifyOtp(String email, String code) async {
    if (authError != null) throw authError!;
    verifiedOtps.add((email, code));
    if (code != expectedOtp) {
      throw const SyncAuthException(SyncAuthErrorKind.invalidOrExpiredOtp);
    }
    final session = SyncAuthSession(userId: nextVerifiedUserId, email: email);
    _currentSession = session;
    _authController.add(SyncAuthSignedIn(session));
    return session;
  }

  @override
  Future<SyncAuthSession> completeAuthCallback(
    String rawUrl, {
    String? email,
  }) async {
    if (authError != null) throw authError!;
    final session = SyncAuthSession(
      userId: nextVerifiedUserId,
      email: email ?? 'callback@example.com',
    );
    _currentSession = session;
    _authController.add(SyncAuthSignedIn(session));
    return session;
  }

  @override
  Future<void> signOut() async {
    if (signOutError != null) throw signOutError!;
    _currentSession = null;
    _authController.add(const SyncAuthSignedOut());
  }

  @override
  Future<List<CustomPlatformDto>> upsertCustomPlatforms(
    List<CustomPlatformDto> items,
  ) async {
    _maybeFail();
    pushOrder.add('custom_platforms');
    final stamp = nextServerTimestamp();
    final out = <CustomPlatformDto>[];
    for (final item in items) {
      final json = item.toRemoteJson();
      pushedPayloads.add(json);
      final stored = CustomPlatformDto.fromRemoteJson({
        ...json,
        'updated_at': stamp.toIso8601String(),
      });
      customPlatforms[stored.id] = stored;
      out.add(stored);
    }
    return out;
  }

  @override
  Future<List<AccountDto>> upsertAccounts(List<AccountDto> items) async {
    _maybeFail();
    final deletedCount = items.where((a) => a.deletedAt != null).length;
    pushOrder.add(
      deletedCount == items.length ? 'accounts:deleted' : 'accounts:active',
    );
    final stamp = nextServerTimestamp();
    final out = <AccountDto>[];
    for (final item in items) {
      final json = item.toRemoteJson();
      pushedPayloads.add(json);
      final stored = AccountDto.fromRemoteJson({
        ...json,
        'updated_at': stamp.toIso8601String(),
      });
      if (stored.deletedAt == null) {
        final clash = accounts.values.any(
          (a) =>
              a.id != stored.id &&
              a.userId == stored.userId &&
              a.platformId == stored.platformId &&
              a.label == stored.label &&
              a.deletedAt == null,
        );
        if (clash) {
          throw const SyncRemoteException(
            kind: SyncFailureKind.error,
            message: 'duplicate key value violates accounts_label_unique',
          );
        }
      }
      accounts[stored.id] = stored;
      out.add(stored);
    }
    return out;
  }

  @override
  Future<List<SubscriptionDto>> upsertSubscriptions(
    List<SubscriptionDto> items,
  ) async {
    if (onBeforePushSubscriptions != null) {
      await onBeforePushSubscriptions!();
    }
    _maybeFail();
    pushOrder.add('subscriptions');
    final stamp = nextServerTimestamp();
    final out = <SubscriptionDto>[];
    for (final item in items) {
      final json = item.toRemoteJson();
      pushedPayloads.add(json);
      final stored = SubscriptionDto.fromRemoteJson({
        ...json,
        'updated_at': stamp.toIso8601String(),
      });
      final parent = accounts[stored.accountId];
      if (parent == null || parent.userId != stored.userId) {
        throw const SyncRemoteException(
          kind: SyncFailureKind.error,
          message: 'violates foreign key subscriptions_account_owner_fkey',
        );
      }
      subscriptions[stored.id] = stored;
      out.add(stored);
    }
    return out;
  }

  @override
  Future<List<CustomPlatformDto>> fetchCustomPlatforms({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) async {
    if (onBeforeFetchCustomPlatforms != null) {
      await onBeforeFetchCustomPlatforms!();
    }
    _maybeFail();
    fetchCursors.add((SyncTable.customPlatforms, after));
    final matching =
        [
          for (final r in customPlatforms.values)
            if (r.userId == userId &&
                _matchesCursor(r.serverUpdatedAt!, r.id, after))
              r,
        ]..sort(
          (a, b) => _compareKeyset(
            a.serverUpdatedAt!,
            a.id,
            b.serverUpdatedAt!,
            b.id,
          ),
        );
    return matching.take(limit).toList();
  }

  @override
  Future<List<AccountDto>> fetchAccounts({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) async {
    _maybeFail();
    fetchCursors.add((SyncTable.accounts, after));
    final matching =
        [
          for (final r in accounts.values)
            if (r.userId == userId &&
                _matchesCursor(r.serverUpdatedAt!, r.id, after))
              r,
        ]..sort(
          (a, b) => _compareKeyset(
            a.serverUpdatedAt!,
            a.id,
            b.serverUpdatedAt!,
            b.id,
          ),
        );
    return matching.take(limit).toList();
  }

  @override
  Future<List<SubscriptionDto>> fetchSubscriptions({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) async {
    if (onBeforeFetchSubscriptions != null) {
      await onBeforeFetchSubscriptions!();
    }
    _maybeFail();
    fetchCursors.add((SyncTable.subscriptions, after));
    final matching =
        [
          for (final r in subscriptions.values)
            if (r.userId == userId &&
                _matchesCursor(r.serverUpdatedAt!, r.id, after))
              r,
        ]..sort(
          (a, b) => _compareKeyset(
            a.serverUpdatedAt!,
            a.id,
            b.serverUpdatedAt!,
            b.id,
          ),
        );
    return matching.take(limit).toList();
  }

  @override
  SyncRealtimeSubscription subscribeChanges({
    required String userId,
    required void Function(SyncTable table) onChange,
  }) {
    activeRealtimeSubscriptions++;
    _realtimeListeners.add(onChange);
    return _FakeRealtimeSub(() {
      if (_realtimeListeners.remove(onChange)) {
        activeRealtimeSubscriptions--;
      }
    });
  }

  Future<void> dispose() => _authController.close();
}

class _FakeRealtimeSub implements SyncRealtimeSubscription {
  _FakeRealtimeSub(this._onCancel);

  final void Function() _onCancel;

  @override
  Future<void> cancel() async => _onCancel();
}
