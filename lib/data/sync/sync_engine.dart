import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart' show Characters;
import 'package:uuid/uuid.dart';

import '../../domain/entities/read_status.dart';
import '../../domain/services/clock.dart';
import '../../shared/app_logger.dart';
import '../local/app_database.dart';
import '../local/local_user_backfill.dart';
import '../local/session_cleaner.dart';
import '../remote/auth_callback_link.dart';
import '../remote/dto/account_dto.dart';
import '../remote/dto/custom_platform_dto.dart';
import '../remote/dto/subscription_dto.dart';
import '../remote/sync_remote_gateway.dart';
import '../repositories/sync_auth_exception.dart';
import '../repositories/sync_service.dart';
import '../repositories/sync_state.dart';
import 'change_queue.dart';
import 'sync_cursor_store.dart';
import 'sync_dirty.dart';
import 'sync_metadata_store.dart';

/// Bidirectional offline-first sync engine between Drift SQLite and Supabase
/// (docs/architecture.md §4, §5, §13, §16.12).
///
/// Key guarantees:
/// - Pull-before-push so newer remote rows win conflicts instead of being
///   overwritten by stale local dirty edits (LWW by server `updated_at`).
/// - Lossless composite keyset pagination `(updated_at ASC, id ASC)` so batch
///   upserts sharing `pg_catalog.now()` never skip rows across page boundaries.
/// - Safe orphan handling: if a pulled subscription arrives before its parent
///   account is pulled locally, the cursor stops strictly before that row and
///   schedules at most one bounded compensating resync.
/// - Session-staleness guards after every remote RPC so `signOut()` /
///   `dispose()` racing with in-flight network calls never writes stale rows
///   or re-persists cleared cursors.
/// - FK-safe ordering: `custom_platforms` → `accounts` (tombstones first so
///   active label reuse succeeds) → `subscriptions`.
/// - Soft-delete only (`deleted_at`); never issues Postgres `DELETE`.
/// - Cross-account switch protection: if local data belongs to a different
///   account, sync pauses in `SyncState.error` without polluting either account.
class SyncEngine implements SyncService {
  SyncEngine({
    required AppDatabase db,
    required this._auth,
    required this._remote,
    required this._clock,
    required this._sessionCleaner,
    this._uuid = const Uuid(),
    this._writeDebounce = const Duration(seconds: 2),
    this._realtimeDebounce = const Duration(milliseconds: 500),
    this._retryDelays = defaultRetryDelays,
    this._pushBatchSize = 200,
    this._pullPageSize = 500,
  }) : _db = db,
       _cursors = SyncCursorStore(db),
       _metadata = SyncMetadataStore(db),
       _state = _initialStateFor(_auth);

  /// Offline-only instance for unit tests when Supabase is unconfigured.
  /// Production DI uses `LocalOnlySyncService` directly.
  SyncEngine.localOnly()
    : _db = null,
      _auth = null,
      _remote = null,
      _clock = null,
      _sessionCleaner = null,
      _cursors = null,
      _metadata = null,
      _uuid = const Uuid(),
      _writeDebounce = const Duration(seconds: 2),
      _realtimeDebounce = const Duration(milliseconds: 500),
      _retryDelays = const [],
      _pushBatchSize = 200,
      _pullPageSize = 500,
      _state = const SyncState.notConfigured();

  static SyncState _initialStateFor(SyncAuthGateway? auth) {
    final session = auth?.currentSession;
    if (session != null && session.userId.isNotEmpty) {
      return SyncState.idle(email: session.email);
    }
    return const SyncState.signedOut();
  }

  static const List<Duration> defaultRetryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
    Duration(seconds: 120),
  ];

  static const crossAccountBlockedMessage = '本机已有其他账号的数据，已暂停同步以防混入当前账号';

  final AppDatabase? _db;
  final SyncAuthGateway? _auth;
  final SyncRemoteDataSource? _remote;
  final Clock? _clock;
  final SessionCleaner? _sessionCleaner;
  final SyncCursorStore? _cursors;
  final SyncMetadataStore? _metadata;
  final Uuid _uuid;
  final Duration _writeDebounce;
  final Duration _realtimeDebounce;
  final List<Duration> _retryDelays;
  final int _pushBatchSize;
  final int _pullPageSize;

  final _states = StreamController<SyncState>.broadcast();
  SyncState _state;

  SyncAuthSession? _activeSession;
  DateTime? _lastSyncedAt;
  bool _accountMismatchBlocked = false;
  bool _verifyingOtp = false;
  bool _ignoreCachedSession = false;
  bool _activating = false;
  bool _started = false;
  bool _disposed = false;

  StreamSubscription<SyncAuthEvent>? _authSub;
  SyncRealtimeSubscription? _realtimeSub;
  ChangeQueue? _changeQueue;
  Timer? _realtimeTimer;
  Timer? _retryTimer;
  int _retryAttempt = 0;

  Future<void>? _inFlight;
  SyncAuthSession? _flightSession;
  bool _resyncRequested = false;
  bool _orphanRetryUsed = false;

  bool get isConfigured => _auth != null && _remote != null && _db != null;

  /// True when signed in with an account different from the owner of existing
  /// local data; sync is paused until resolved.
  bool get isAccountMismatchBlocked => _accountMismatchBlocked;

  SyncState get currentState => _state;

  // Each login owns a distinct session object, even after a rapid re-login
  // with the same user id. Earlier requests must not acknowledge newer edits.
  bool _isSessionStale(SyncAuthSession session) =>
      _disposed || !identical(_activeSession, session);

  @override
  Stream<SyncState> watchState() => Stream.multi((out) {
    final sub = _states.stream.listen(out.add, onDone: out.close);
    out.onCancel = sub.cancel;
    out.add(_state);
  });

  /// Count changes, not subscriptions. Account and platform edits, including
  /// pending deletions, also need a server acknowledgement.
  Stream<int> watchPendingCount() {
    final db = _db;
    if (db == null) return Stream.value(0);
    final counts = [
      for (final table in SyncTable.values)
        '(SELECT count(*) FROM ${table.remoteName} WHERE dirty = 1 OR server_updated_at IS NULL)',
    ].join(' + ');
    return db
        .customSelect(
          'SELECT $counts AS pending',
          readsFrom: {db.customPlatforms, db.accounts, db.subscriptions},
        )
        .watchSingle()
        .map((r) => r.read<int>('pending'))
        .distinct();
  }

  void _setState(SyncState next) {
    if (_disposed || _state == next) return;
    _state = next;
    _states.add(next);
  }

  /// Starts observing auth sessions, restores any existing session, and kicks
  /// off an initial sync when already signed in. Safe to call in local-only mode.
  Future<void> start() async {
    if (_started || _disposed || !isConfigured) return;
    _started = true;
    _authSub = _auth!.authChanges.listen(_onAuthEvent);
    final existing = _auth.currentSession;
    if (existing != null && existing.userId.isNotEmpty) {
      await _activateSession(existing);
    } else {
      _setState(const SyncState.signedOut());
    }
  }

  /// Called when the app returns to the foreground (§5).
  Future<void> onResumed() async {
    if (_disposed ||
        !isConfigured ||
        _activeSession == null ||
        _accountMismatchBlocked) {
      return;
    }
    _resetRetry();
    await syncNow();
  }

  @override
  Future<void> sendOtp(String email) async {
    final auth = _requireAuth();
    final normalized = _validateAndNormalizeEmail(email);
    try {
      await auth.sendOtp(normalized);
    } on Object catch (e) {
      throw mapSyncAuthError(e);
    }
  }

  @override
  Future<void> verifyOtp(String email, String code) async {
    final auth = _requireAuth();
    final normalizedEmail = _validateAndNormalizeEmail(email);
    final normalizedCode = code.replaceAll(RegExp(r'[\s\-]'), '').trim();
    if (!RegExp(r'^\d{6,10}$').hasMatch(normalizedCode)) {
      throw const SyncAuthException(SyncAuthErrorKind.invalidOrExpiredOtp);
    }
    _verifyingOtp = true;
    final SyncAuthSession session;
    try {
      session = await auth.verifyOtp(normalizedEmail, normalizedCode);
    } on Object catch (e) {
      throw mapSyncAuthError(e);
    } finally {
      _verifyingOtp = false;
    }
    await _activateSession(session);
  }

  @override
  Future<void> completeAuthCallback(String rawUrl, {String? email}) async {
    final auth = _requireAuth();
    final parsed = parseAuthCallbackLink(rawUrl);
    if (parsed == null || parsed.hasError) {
      throw const SyncAuthException(SyncAuthErrorKind.invalidOrExpiredOtp);
    }
    final normalizedEmail = email?.trim().isEmpty ?? true
        ? null
        : email!.trim().toLowerCase();
    _verifyingOtp = true;
    final SyncAuthSession session;
    try {
      session = await auth.completeAuthCallback(
        rawUrl.trim(),
        email: normalizedEmail,
      );
    } on Object catch (e) {
      throw mapSyncAuthError(e);
    } finally {
      _verifyingOtp = false;
    }
    await _activateSession(session);
  }

  /// Signs out of cloud sync only: local subscriptions, accounts, platforms,
  /// device settings, WebView sessions, pending dirty flags, and the recorded
  /// local data owner are all preserved so signing back in with the same email
  /// resumes syncing cleanly. Never throws even if remote sign-out fails.
  @override
  Future<void> signOut() async {
    if (!isConfigured) {
      _setState(const SyncState.notConfigured());
      return;
    }
    _ignoreCachedSession = true;
    await _deactivateSession(clearCursors: true);
    try {
      await _auth!.signOut();
      _ignoreCachedSession = _auth.currentSession != null;
    } on Object catch (e) {
      appLogger.w(
        'Remote sign-out failed (${e.runtimeType}), sync stays paused',
      );
    }
  }

  @override
  Future<void> syncNow() async {
    if (_disposed || !isConfigured) return;
    if (_activating) return;
    final session =
        _activeSession ?? (_ignoreCachedSession ? null : _auth!.currentSession);
    if (session == null || session.userId.isEmpty) {
      _setState(const SyncState.signedOut());
      return;
    }
    if (_activeSession?.userId != session.userId) {
      return _activateSession(session);
    }
    if (_accountMismatchBlocked) {
      _setState(
        SyncState.error(
          email: session.email,
          message: crossAccountBlockedMessage,
          lastSyncedAt: _lastSyncedAt,
        ),
      );
      return;
    }
    _resetRetry();
    return _runSingleFlight(session);
  }

  /// Disposes subscriptions and timers.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _activeSession = null;
    _cancelTimers();
    await _authSub?.cancel();
    _authSub = null;
    await _stopActiveWatchers();
    await _states.close();
  }

  void _onAuthEvent(SyncAuthEvent event) {
    if (_disposed) return;
    switch (event) {
      case SyncAuthSignedIn(:final session):
        if (_verifyingOtp || _ignoreCachedSession || session.userId.isEmpty) {
          return;
        }
        if (_activeSession?.userId == session.userId) return;
        unawaited(_activateSession(session));
      case SyncAuthSignedOut():
        if (_activeSession == null && _state is SyncSignedOut) return;
        unawaited(_deactivateSession(clearCursors: false));
    }
  }

  Future<void> _activateSession(SyncAuthSession credentials) async {
    if (_disposed || !isConfigured) return;
    final session = SyncAuthSession(
      userId: credentials.userId,
      email: credentials.email,
    );
    final switchedActive =
        _activeSession != null && _activeSession!.userId != session.userId;
    _activeSession = session;
    _activating = true;
    _ignoreCachedSession = false;
    _cancelTimers();
    _resetRetry();
    try {
      if (switchedActive) {
        await _stopActiveWatchers();
        if (_isSessionStale(session)) return;
        await _cursors!.clearAll();
        if (_isSessionStale(session)) return;
      }
      final last = await _metadata!.readLastSyncedAt(session.userId);
      if (_isSessionStale(session)) return;
      _lastSyncedAt = last;

      // Cross-account protection: never silently upload or mix local data from
      // a previous account into a newly signed-in account.
      if (await _hasForeignLocalData(session.userId)) {
        if (_isSessionStale(session)) return;
        _accountMismatchBlocked = true;
        await _stopActiveWatchers();
        if (_isSessionStale(session)) return;
        appLogger.w(
          'Cross-account sign-in detected: local data belongs to another '
          'account; pausing sync to prevent cross-account upload.',
        );
        _setState(
          SyncState.error(
            email: session.email,
            message: crossAccountBlockedMessage,
            lastSyncedAt: _lastSyncedAt,
          ),
        );
        return;
      }
      if (_isSessionStale(session)) return;

      _accountMismatchBlocked = false;
      await _metadata.writeLocalOwner(
        SyncLocalOwner(userId: session.userId, email: session.email),
      );
      if (_isSessionStale(session)) return;

      // Assign any rows created while signed out (`user_id IS NULL`) to this user
      // before the first push (§3.1).
      await backfillLocalUserId(_db!, session.userId);
      if (_isSessionStale(session)) return;

      _changeQueue ??= ChangeQueue(
        db: _db,
        debounce: _writeDebounce,
        onDirty: () {
          if (_disposed || _activeSession == null || _accountMismatchBlocked) {
            return;
          }
          _resetRetry();
          unawaited(_runSingleFlight(_activeSession!));
        },
      )..start();

      _realtimeSub ??= _remote!.subscribeChanges(
        userId: session.userId,
        onChange: (_) => _scheduleRealtimePull(),
      );
    } catch (_) {
      if (!_isSessionStale(session)) {
        _activeSession = null;
        _activating = false;
        _setState(SyncState.error(email: session.email, message: '同步准备失败，请重试'));
      }
      return;
    } finally {
      if (!_isSessionStale(session)) _activating = false;
    }
    if (!_isSessionStale(session)) await _runSingleFlight(session);
  }

  /// Returns true if local Drift tables contain data owned by another user
  /// (either explicit `user_id != incomingUserId` rows, or non-empty local
  /// rows while `sync_local_owner` belongs to a different user).
  Future<bool> _hasForeignLocalData(String incomingUserId) async {
    final db = _db!;
    final foreignPlatform =
        await (db.select(db.customPlatforms)..where(
              (t) =>
                  t.userId.isNotNull() & t.userId.equals(incomingUserId).not(),
            ))
            .get();
    if (foreignPlatform.isNotEmpty) return true;

    final foreignAccount =
        await (db.select(db.accounts)..where(
              (t) =>
                  t.userId.isNotNull() & t.userId.equals(incomingUserId).not(),
            ))
            .get();
    if (foreignAccount.isNotEmpty) return true;

    final foreignSub =
        await (db.select(db.subscriptions)..where(
              (t) =>
                  t.userId.isNotNull() & t.userId.equals(incomingUserId).not(),
            ))
            .get();
    if (foreignSub.isNotEmpty) return true;

    final owner = await _metadata!.readLocalOwner();
    if (owner != null && owner.userId != incomingUserId) {
      final hasAnyPlatforms =
          (await db.select(db.customPlatforms).get()).isNotEmpty;
      final hasAnyAccounts = (await db.select(db.accounts).get()).isNotEmpty;
      final hasAnySubs = (await db.select(db.subscriptions).get()).isNotEmpty;
      if (hasAnyPlatforms || hasAnyAccounts || hasAnySubs) {
        return true;
      }
    }
    return false;
  }

  Future<void> _deactivateSession({required bool clearCursors}) async {
    _activeSession = null;
    _activating = false;
    _lastSyncedAt = null;
    _accountMismatchBlocked = false;
    _resyncRequested = false;
    _cancelTimers();
    await _stopActiveWatchers();
    if (clearCursors && _cursors != null) {
      await _cursors.clearAll();
    }
    _setState(const SyncState.signedOut());
  }

  Future<void> _stopActiveWatchers() async {
    final rt = _realtimeSub;
    _realtimeSub = null;
    final queue = _changeQueue;
    _changeQueue = null;
    if (queue != null) await queue.dispose();
    if (rt != null) {
      try {
        await rt.cancel();
      } on Object catch (e) {
        appLogger.w('Cancelling realtime subscription failed: $e');
      }
    }
  }

  void _scheduleRealtimePull() {
    if (_disposed || _activeSession == null || _accountMismatchBlocked) return;
    _realtimeTimer?.cancel();
    _realtimeTimer = Timer(_realtimeDebounce, () {
      if (_disposed || _activeSession == null || _accountMismatchBlocked) {
        return;
      }
      unawaited(_runSingleFlight(_activeSession!));
    });
  }

  void _resetRetry() {
    _retryAttempt = 0;
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _cancelTimers() {
    _realtimeTimer?.cancel();
    _realtimeTimer = null;
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _scheduleRetry() {
    if (_disposed || _activeSession == null || _accountMismatchBlocked) return;
    if (_retryAttempt >= _retryDelays.length) return;
    final delay = _retryDelays[_retryAttempt++];
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      if (_disposed || _activeSession == null || _accountMismatchBlocked) {
        return;
      }
      unawaited(_runSingleFlight(_activeSession!));
    });
  }

  Future<void> _runSingleFlight(SyncAuthSession session) {
    if (_isSessionStale(session) || _activating || _accountMismatchBlocked) {
      return Future.value();
    }
    if (_inFlight != null) {
      if (!identical(_flightSession, session)) {
        return _inFlight!.then((_) => _runSingleFlight(session));
      }
      _resyncRequested = true;
      return _inFlight!;
    }
    _flightSession = session;
    final future = _executeSyncLoop(session);
    _inFlight = future;
    future.whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
        _flightSession = null;
      }
    });
    return future;
  }

  Future<void> _executeSyncLoop(SyncAuthSession session) async {
    _orphanRetryUsed = false;
    do {
      _resyncRequested = false;
      if (_isSessionStale(session) || _accountMismatchBlocked) return;
      await _runOnce(session);
    } while (_resyncRequested &&
        !_isSessionStale(session) &&
        !_accountMismatchBlocked);
  }

  Future<void> _runOnce(SyncAuthSession session) async {
    final userId = session.userId;
    final email = session.email;
    _setState(SyncState.syncing(email: email, lastSyncedAt: _lastSyncedAt));
    try {
      // Claim any rows created locally while signed in with user_id = null.
      await backfillLocalUserId(_db!, userId);
      if (_isSessionStale(session)) return;

      // 1. Pull incremental remote changes first so newer remote rows win
      //    conflicts before we push local dirty rows (§5).
      await _pullCustomPlatforms(session);
      if (_isSessionStale(session)) return;

      await _pullAccounts(session);
      if (_isSessionStale(session)) return;

      await _pullSubscriptions(session);
      if (_isSessionStale(session)) return;

      // 2. Push remaining local dirty rows in FK-safe order.
      await _pushCustomPlatforms(session);
      if (_isSessionStale(session)) return;

      await _pushAccounts(session);
      if (_isSessionStale(session)) return;

      await _pushSubscriptions(session);
      if (_isSessionStale(session)) return;

      final completedAt = _clock!.now().toUtc();
      await _metadata!.writeLastSyncedAt(userId, completedAt);
      if (_isSessionStale(session)) return;

      _lastSyncedAt = completedAt;
      _resetRetry();
      _setState(SyncState.idle(email: email, lastSyncedAt: completedAt));
    } on Object catch (e) {
      if (_isSessionStale(session)) return;
      final failure = classifySyncError(e);
      switch (failure.kind) {
        case SyncFailureKind.authExpired:
          appLogger.w(
            'Sync auth session expired (${failure.logMessage}); signing out locally.',
          );
          await _deactivateSession(clearCursors: false);
        case SyncFailureKind.offline:
          appLogger.w('Sync offline: ${failure.logMessage}');
          _setState(
            SyncState.offline(email: email, lastSyncedAt: _lastSyncedAt),
          );
          _scheduleRetry();
        case SyncFailureKind.cloudUnavailable:
          appLogger.w('Cloud sync unavailable: ${failure.logMessage}');
          _setState(
            SyncState.cloudUnavailable(
              email: email,
              lastSyncedAt: _lastSyncedAt,
            ),
          );
          _scheduleRetry();
        case SyncFailureKind.error:
          appLogger.e('Sync failed: ${failure.logMessage}');
          _setState(
            SyncState.error(
              email: email,
              message: failure.userMessage,
              lastSyncedAt: _lastSyncedAt,
            ),
          );
          _scheduleRetry();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Pull (incremental by `(user_id, updated_at, id)` composite keyset cursor)
  // ---------------------------------------------------------------------------

  Future<void> _pullCustomPlatforms(SyncAuthSession session) async {
    final userId = session.userId;
    final db = _db!;
    final remote = _remote!;
    final cursors = _cursors!;
    var cursor = await cursors.read(userId, SyncTable.customPlatforms);

    while (true) {
      if (_isSessionStale(session)) return;
      final page = await remote.fetchCustomPlatforms(
        userId: userId,
        after: cursor,
        limit: _pullPageSize,
      );
      if (_isSessionStale(session)) return;
      if (page.isEmpty) break;
      if (page.any(
        (row) => row.userId != userId || row.serverUpdatedAt == null,
      )) {
        throw StateError('Unexpected sync page');
      }

      final syncedAt = _clock!.now().toUtc();
      final pageLast = page.last;
      final nextCursor = SyncCursor(
        updatedAt: pageLast.serverUpdatedAt!.toUtc(),
        lastId: pageLast.id,
      );

      await db.transaction(() async {
        for (final dto in page) {
          final serverTime = dto.serverUpdatedAt!.toUtc();
          final existing = await (db.select(
            db.customPlatforms,
          )..where((t) => t.id.equals(dto.id))).getSingleOrNull();

          if (!_shouldApplyRemote(
            table: SyncTable.customPlatforms,
            id: dto.id,
            remoteUpdatedAt: serverTime,
            existing: existing == null
                ? null
                : (
                    dirty: existing.dirty,
                    serverUpdatedAt: existing.serverUpdatedAt,
                  ),
          )) {
            continue;
          }

          await db
              .into(db.customPlatforms)
              .insertOnConflictUpdate(
                dto.toLocalCompanion(
                  syncedAt: syncedAt,
                  existingLocalIconPath: existing?.localIconPath,
                  existingCategory: existing?.category,
                ),
              );
        }
      });

      if (_isSessionStale(session)) return;
      await cursors.advance(userId, SyncTable.customPlatforms, nextCursor);
      if (page.length < _pullPageSize ||
          (cursor != null && !nextCursor.isAfter(cursor))) {
        break;
      }
      cursor = nextCursor;
    }
  }

  Future<void> _pullAccounts(SyncAuthSession session) async {
    final userId = session.userId;
    final db = _db!;
    final remote = _remote!;
    final cursors = _cursors!;
    var cursor = await cursors.read(userId, SyncTable.accounts);

    while (true) {
      if (_isSessionStale(session)) return;
      final page = await remote.fetchAccounts(
        userId: userId,
        after: cursor,
        limit: _pullPageSize,
      );
      if (_isSessionStale(session)) return;
      if (page.isEmpty) break;
      if (page.any(
        (row) => row.userId != userId || row.serverUpdatedAt == null,
      )) {
        throw StateError('Unexpected sync page');
      }

      // Capture maximal cursor from the server-ordered `(updated_at, id)` page
      // BEFORE reordering deleted-first for SQLite unique-label safety.
      final pageLast = page.last;
      final nextCursor = SyncCursor(
        updatedAt: pageLast.serverUpdatedAt!.toUtc(),
        lastId: pageLast.id,
      );

      // Apply soft-deleted accounts first so label reuse on another device
      // does not violate the local `accounts_label_unique` partial index.
      final ordered = [
        ...page.where((a) => a.deletedAt != null),
        ...page.where((a) => a.deletedAt == null),
      ];
      final syncedAt = _clock!.now().toUtc();
      final sessionsToClear = <String>[];

      await db.transaction(() async {
        for (final dto in ordered) {
          final serverTime = dto.serverUpdatedAt!.toUtc();
          final existing = await (db.select(
            db.accounts,
          )..where((t) => t.id.equals(dto.id))).getSingleOrNull();

          if (!_shouldApplyRemote(
            table: SyncTable.accounts,
            id: dto.id,
            remoteUpdatedAt: serverTime,
            existing: existing == null
                ? null
                : (
                    dirty: existing.dirty,
                    serverUpdatedAt: existing.serverUpdatedAt,
                  ),
          )) {
            continue;
          }

          if (dto.deletedAt == null) {
            await _resolveLocalAccountLabelCollision(
              db: db,
              incomingId: dto.id,
              platformId: dto.platformId,
              label: dto.label,
              now: syncedAt,
            );
          } else if (existing != null && existing.deletedAt == null) {
            sessionsToClear.add(existing.sessionKey);
          }

          await db
              .into(db.accounts)
              .insertOnConflictUpdate(
                dto.toLocalCompanion(
                  syncedAt: syncedAt,
                  sessionKey: existing?.sessionKey ?? _uuid.v4(),
                  existingLastReadAt: existing?.lastReadAt,
                  existingReadStatus: existing?.readStatus ?? ReadStatus.never,
                ),
              );
        }
      });

      if (_isSessionStale(session)) return;
      for (final sessionKey in sessionsToClear) {
        try {
          await _sessionCleaner!.clear(sessionKey);
        } on Object catch (e) {
          appLogger.w(
            'Clearing web session for remotely deleted account failed: $e',
          );
        }
      }

      if (_isSessionStale(session)) return;
      await cursors.advance(userId, SyncTable.accounts, nextCursor);
      if (page.length < _pullPageSize ||
          (cursor != null && !nextCursor.isAfter(cursor))) {
        break;
      }
      cursor = nextCursor;
    }
  }

  Future<void> _pullSubscriptions(SyncAuthSession session) async {
    final userId = session.userId;
    final db = _db!;
    final remote = _remote!;
    final cursors = _cursors!;
    var cursor = await cursors.read(userId, SyncTable.subscriptions);

    while (true) {
      if (_isSessionStale(session)) return;
      final page = await remote.fetchSubscriptions(
        userId: userId,
        after: cursor,
        limit: _pullPageSize,
      );
      if (_isSessionStale(session)) return;
      if (page.isEmpty) break;
      if (page.any(
        (row) => row.userId != userId || row.serverUpdatedAt == null,
      )) {
        throw StateError('Unexpected sync page');
      }

      final syncedAt = _clock!.now().toUtc();
      SyncCursor? safeCursor;
      var hitOrphan = false;

      await db.transaction(() async {
        for (final dto in page) {
          final serverTime = dto.serverUpdatedAt!.toUtc();
          final rowCursor = SyncCursor(updatedAt: serverTime, lastId: dto.id);
          final existing = await (db.select(
            db.subscriptions,
          )..where((t) => t.id.equals(dto.id))).getSingleOrNull();

          if (!_shouldApplyRemote(
            table: SyncTable.subscriptions,
            id: dto.id,
            remoteUpdatedAt: serverTime,
            existing: existing == null
                ? null
                : (
                    dirty: existing.dirty,
                    serverUpdatedAt: existing.serverUpdatedAt,
                  ),
          )) {
            safeCursor = rowCursor;
            continue;
          }

          // Guard local foreign key (`account_id REFERENCES accounts(id)`).
          // If the parent account hasn't been pulled yet, stop advancing
          // `safeCursor` strictly before this row so it is never lost.
          final parentExists =
              await (db.select(
                db.accounts,
              )..where((t) => t.id.equals(dto.accountId))).getSingleOrNull() !=
              null;
          if (!parentExists) {
            appLogger.w(
              'Deferring remote subscription ${dto.id}: parent account missing locally.',
            );
            hitOrphan = true;
            break;
          }

          await db
              .into(db.subscriptions)
              .insertOnConflictUpdate(dto.toLocalCompanion(syncedAt: syncedAt));
          safeCursor = rowCursor;
        }
      });

      if (_isSessionStale(session)) return;
      if (safeCursor != null) {
        await cursors.advance(userId, SyncTable.subscriptions, safeCursor!);
      }
      if (hitOrphan) {
        if (!_orphanRetryUsed) {
          _orphanRetryUsed = true;
          _resyncRequested = true;
        }
        break;
      }
      if (page.length < _pullPageSize ||
          safeCursor == null ||
          (cursor != null && !safeCursor!.isAfter(cursor))) {
        break;
      }
      cursor = safeCursor;
    }
  }

  /// Last-writer-wins conflict policy based on server `updated_at` (§5):
  /// - No local row → apply remote.
  /// - Local row is dirty:
  ///   - Remote `updated_at` is newer than local `serverUpdatedAt` (or local
  ///     was never synced yet, i.e. same UUID conflict) → remote wins, discard
  ///     local edit and log.
  ///   - Otherwise → keep local dirty row to push.
  /// - Local row is clean → skip if `remoteUpdatedAt <= localServerTime`
  ///   (avoids redundant writes on Realtime self-echoes).
  bool _shouldApplyRemote({
    required SyncTable table,
    required String id,
    required DateTime remoteUpdatedAt,
    required ({bool dirty, DateTime? serverUpdatedAt})? existing,
  }) {
    if (existing == null) return true;
    final localServerTime = existing.serverUpdatedAt?.toUtc();
    final localDirty = isRowDirty(
      dirty: existing.dirty,
      serverUpdatedAt: localServerTime,
    );
    if (localDirty) {
      final remoteIsNewer =
          localServerTime == null || remoteUpdatedAt.isAfter(localServerTime);
      if (remoteIsNewer) {
        appLogger.w(
          'Sync conflict on ${table.remoteName} row $id: '
          'remote version is newer; discarding local changes.',
        );
        return true;
      }
      return false;
    }
    if (localServerTime != null && !remoteUpdatedAt.isAfter(localServerTime)) {
      return false;
    }
    return true;
  }

  Future<void> _resolveLocalAccountLabelCollision({
    required AppDatabase db,
    required String incomingId,
    required String platformId,
    required String label,
    required DateTime now,
  }) async {
    final clash =
        await (db.select(db.accounts)..where(
              (t) =>
                  t.platformId.equals(platformId) &
                  t.label.equals(label) &
                  t.deletedAt.isNull() &
                  t.id.equals(incomingId).not(),
            ))
            .getSingleOrNull();
    if (clash == null) return;

    final existingLabels =
        (await (db.select(db.accounts)..where(
                  (t) => t.platformId.equals(platformId) & t.deletedAt.isNull(),
                ))
                .get())
            .map((a) => a.label)
            .toSet();

    var renamed = _appendSuffix(label, ' (本机)');
    var n = 2;
    while (existingLabels.contains(renamed)) {
      renamed = _appendSuffix(label, ' ($n)');
      n++;
    }

    appLogger.w(
      'Sync account label collision on platform $platformId for row '
      '${clash.id}; renaming local account.',
    );
    await (db.update(db.accounts)..where((t) => t.id.equals(clash.id))).write(
      AccountsCompanion(
        label: Value(renamed),
        localUpdatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  }

  /// Appends [suffix] while keeping the resulting label within 60 characters
  /// (both UTF-16 code units for Drift `withLength(max: 60)` and Unicode
  /// code points for Postgres `char_length <= 60`) without ever splitting a
  /// surrogate pair or extended grapheme cluster.
  static String _appendSuffix(String label, String suffix) {
    final maxCodeUnits = 60 - suffix.length;
    final maxRunes = 60 - suffix.runes.length;
    final buf = StringBuffer();
    var units = 0;
    var runes = 0;
    for (final grapheme in Characters(label)) {
      final gUnits = grapheme.length;
      final gRunes = grapheme.runes.length;
      if (units + gUnits > maxCodeUnits || runes + gRunes > maxRunes) {
        break;
      }
      buf.write(grapheme);
      units += gUnits;
      runes += gRunes;
    }
    return '$buf$suffix';
  }

  // ---------------------------------------------------------------------------
  // Push (dirty rows only, batched upsert, never DELETE)
  // ---------------------------------------------------------------------------

  Future<void> _pushCustomPlatforms(SyncAuthSession session) async {
    final userId = session.userId;
    final db = _db!;
    final rows = await (db.select(
      db.customPlatforms,
    )..where((t) => t.userId.equals(userId))).get();
    final dirtyRows = [
      for (final r in rows)
        if (isRowDirty(dirty: r.dirty, serverUpdatedAt: r.serverUpdatedAt)) r,
    ];
    if (dirtyRows.isEmpty) return;

    for (final batch in _chunks(dirtyRows, _pushBatchSize)) {
      if (_isSessionStale(session)) return;
      final sent = [
        for (final r in batch) CustomPlatformDto.fromRow(r, userId: userId),
      ];
      final payloads = {
        for (final row in sent) row.id: jsonEncode(row.toRemoteJson()),
      };
      final confirmed = await _remote!.upsertCustomPlatforms(sent);
      if (_isSessionStale(session)) return;
      _checkReceipt(
        userId,
        payloads.keys,
        confirmed.map((d) => (d.id, d.userId, d.serverUpdatedAt)),
      );
      final syncedAt = _clock!.now().toUtc();
      await db.transaction(() async {
        for (final dto in confirmed) {
          final current = await (db.select(
            db.customPlatforms,
          )..where((t) => t.id.equals(dto.id))).getSingleOrNull();
          if (current == null) continue;
          final serverTime = dto.serverUpdatedAt!.toUtc();
          final unchangedDuringPush =
              payloads[dto.id] ==
              jsonEncode(
                CustomPlatformDto.fromRow(
                  current,
                  userId: userId,
                ).toRemoteJson(),
              );
          if (!unchangedDuringPush) _scheduleRealtimePull();
          await (db.update(
            db.customPlatforms,
          )..where((t) => t.id.equals(dto.id))).write(
            CustomPlatformsCompanion(
              serverUpdatedAt: Value(serverTime),
              syncedAt: Value(syncedAt),
              dirty: unchangedDuringPush
                  ? const Value(false)
                  : const Value.absent(),
            ),
          );
        }
      });
    }
  }

  Future<void> _pushAccounts(SyncAuthSession session) async {
    final userId = session.userId;
    final db = _db!;
    final rows = await (db.select(
      db.accounts,
    )..where((t) => t.userId.equals(userId))).get();
    final dirtyRows = [
      for (final r in rows)
        if (isRowDirty(dirty: r.dirty, serverUpdatedAt: r.serverUpdatedAt)) r,
    ];
    if (dirtyRows.isEmpty) return;

    // Push soft-deleted accounts first so active label reuse succeeds against
    // remote `accounts_label_unique`.
    final deleted = [
      for (final r in dirtyRows)
        if (r.deletedAt != null) r,
    ];
    final active = [
      for (final r in dirtyRows)
        if (r.deletedAt == null) r,
    ];

    for (final group in [deleted, active]) {
      for (final batch in _chunks(group, _pushBatchSize)) {
        if (_isSessionStale(session)) return;
        final sent = [
          for (final r in batch) AccountDto.fromRow(r, userId: userId),
        ];
        final payloads = {
          for (final row in sent) row.id: jsonEncode(row.toRemoteJson()),
        };
        final confirmed = await _remote!.upsertAccounts(sent);
        if (_isSessionStale(session)) return;
        _checkReceipt(
          userId,
          payloads.keys,
          confirmed.map((d) => (d.id, d.userId, d.serverUpdatedAt)),
        );
        final syncedAt = _clock!.now().toUtc();
        await db.transaction(() async {
          for (final dto in confirmed) {
            final current = await (db.select(
              db.accounts,
            )..where((t) => t.id.equals(dto.id))).getSingleOrNull();
            if (current == null) continue;
            final serverTime = dto.serverUpdatedAt!.toUtc();
            final unchangedDuringPush =
                payloads[dto.id] ==
                jsonEncode(
                  AccountDto.fromRow(current, userId: userId).toRemoteJson(),
                );
            if (!unchangedDuringPush) _scheduleRealtimePull();
            await (db.update(
              db.accounts,
            )..where((t) => t.id.equals(dto.id))).write(
              AccountsCompanion(
                serverUpdatedAt: Value(serverTime),
                syncedAt: Value(syncedAt),
                dirty: unchangedDuringPush
                    ? const Value(false)
                    : const Value.absent(),
              ),
            );
          }
        });
      }
    }
  }

  Future<void> _pushSubscriptions(SyncAuthSession session) async {
    final userId = session.userId;
    final db = _db!;
    final rows = await (db.select(
      db.subscriptions,
    )..where((t) => t.userId.equals(userId))).get();
    final dirtyRows = [
      for (final r in rows)
        if (isRowDirty(dirty: r.dirty, serverUpdatedAt: r.serverUpdatedAt)) r,
    ];
    if (dirtyRows.isEmpty) return;

    for (final batch in _chunks(dirtyRows, _pushBatchSize)) {
      if (_isSessionStale(session)) return;
      final sent = [
        for (final r in batch) SubscriptionDto.fromRow(r, userId: userId),
      ];
      final payloads = {
        for (final row in sent) row.id: jsonEncode(row.toRemoteJson()),
      };
      final confirmed = await _remote!.upsertSubscriptions(sent);
      if (_isSessionStale(session)) return;
      _checkReceipt(
        userId,
        payloads.keys,
        confirmed.map((d) => (d.id, d.userId, d.serverUpdatedAt)),
      );
      final syncedAt = _clock!.now().toUtc();
      await db.transaction(() async {
        for (final dto in confirmed) {
          final current = await (db.select(
            db.subscriptions,
          )..where((t) => t.id.equals(dto.id))).getSingleOrNull();
          if (current == null) continue;
          final serverTime = dto.serverUpdatedAt!.toUtc();
          final unchangedDuringPush =
              payloads[dto.id] ==
              jsonEncode(
                SubscriptionDto.fromRow(current, userId: userId).toRemoteJson(),
              );
          if (!unchangedDuringPush) _scheduleRealtimePull();
          await (db.update(
            db.subscriptions,
          )..where((t) => t.id.equals(dto.id))).write(
            SubscriptionsCompanion(
              serverUpdatedAt: Value(serverTime),
              syncedAt: Value(syncedAt),
              dirty: unchangedDuringPush
                  ? const Value(false)
                  : const Value.absent(),
            ),
          );
        }
      });
    }
  }

  // A successful HTTP request alone does not mean every item was accepted.
  // Validate the whole receipt before changing any local dirty flag.
  static void _checkReceipt(
    String owner,
    Iterable<String> sent,
    Iterable<(String, String, DateTime?)> receipt,
  ) {
    final missing = sent.toSet();
    for (final (id, user, updated) in receipt) {
      if (owner != user || updated == null || !missing.remove(id)) {
        throw StateError('Invalid sync acknowledgement');
      }
    }
    if (missing.isNotEmpty) throw StateError('Incomplete sync acknowledgement');
  }

  SyncAuthGateway _requireAuth() {
    final auth = _auth;
    if (auth == null) {
      throw const SyncAuthException(SyncAuthErrorKind.notConfigured);
    }
    return auth;
  }

  static String _validateAndNormalizeEmail(String email) {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalized)) {
      throw const SyncAuthException(SyncAuthErrorKind.invalidEmail);
    }
    return normalized;
  }

  static Iterable<List<T>> _chunks<T>(List<T> items, int size) sync* {
    for (var i = 0; i < items.length; i += size) {
      final end = i + size > items.length ? items.length : i + size;
      yield items.sublist(i, end);
    }
  }
}
