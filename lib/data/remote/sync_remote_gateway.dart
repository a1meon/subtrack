import 'dart:async';
import 'dart:io' show HandshakeException, HttpException, SocketException;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../shared/log_redactor.dart';
import '../repositories/sync_auth_exception.dart';
import 'dto/account_dto.dart';
import 'dto/custom_platform_dto.dart';
import 'dto/subscription_dto.dart';

/// The three Supabase tables synced across devices (docs/architecture.md §4).
///
/// Ordered parent-before-child so pushes and pulls satisfy foreign keys.
enum SyncTable {
  customPlatforms('custom_platforms'),
  accounts('accounts'),
  subscriptions('subscriptions');

  const SyncTable(this.remoteName);

  final String remoteName;
}

/// Composite keyset cursor `(updated_at, id)` for lossless incremental pulls.
///
/// Postgres trigger `enforce_sync_audit_columns()` writes `pg_catalog.now()`,
/// which is identical for every row in a single batch upsert transaction.
/// Tracking [lastId] alongside [updatedAt] prevents skipping rows that share a
/// page-boundary timestamp.
@immutable
class SyncCursor implements Comparable<SyncCursor> {
  const SyncCursor({required this.updatedAt, this.lastId});

  final DateTime updatedAt;

  /// Tie-breaker row ID within the same [updatedAt]; null only for legacy
  /// cursor records persisted before composite cursors existed.
  final String? lastId;

  @override
  int compareTo(SyncCursor other) {
    final byTime = updatedAt.toUtc().compareTo(other.updatedAt.toUtc());
    if (byTime != 0) return byTime;
    final a = lastId;
    final b = other.lastId;
    if (a == b) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    return a.compareTo(b);
  }

  bool isAfter(SyncCursor other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is SyncCursor &&
      other.updatedAt.toUtc() == updatedAt.toUtc() &&
      other.lastId == lastId;

  @override
  int get hashCode => Object.hash(updatedAt.toUtc(), lastId);

  @override
  String toString() =>
      'SyncCursor(${updatedAt.toUtc().toIso8601String()}, lastId: $lastId)';
}

/// Authenticated user identity for cloud sync (no tokens or secrets).
@immutable
class SyncAuthSession {
  const SyncAuthSession({required this.userId, required this.email});

  final String userId;
  final String email;

  @override
  bool operator ==(Object other) =>
      other is SyncAuthSession &&
      other.userId == userId &&
      other.email == email;

  @override
  int get hashCode => Object.hash(userId, email);

  @override
  String toString() => 'SyncAuthSession(userId: $userId)';
}

/// Auth session state changes emitted by [SyncAuthGateway].
sealed class SyncAuthEvent {
  const SyncAuthEvent();
}

final class SyncAuthSignedIn extends SyncAuthEvent {
  const SyncAuthSignedIn(this.session);

  final SyncAuthSession session;
}

final class SyncAuthSignedOut extends SyncAuthEvent {
  const SyncAuthSignedOut();
}

/// Auth boundary for email OTP sign-in and session tracking (§4, §13).
abstract interface class SyncAuthGateway {
  SyncAuthSession? get currentSession;
  Stream<SyncAuthEvent> get authChanges;
  Future<void> sendOtp(String email);
  Future<SyncAuthSession> verifyOtp(String email, String code);
  Future<SyncAuthSession> completeAuthCallback(String rawUrl, {String? email});
  Future<void> signOut();
}

/// Handle for cancelling a Realtime change subscription.
abstract interface class SyncRealtimeSubscription {
  Future<void> cancel();
}

/// Remote data boundary for bidirectional sync (§4, §5).
///
/// Intentionally exposes NO delete methods: the three synced tables use
/// soft-delete tombstones (`deleted_at`) and authenticated clients have no
/// `DELETE` privilege in Postgres.
abstract interface class SyncRemoteDataSource {
  Future<List<CustomPlatformDto>> upsertCustomPlatforms(
    List<CustomPlatformDto> items,
  );
  Future<List<AccountDto>> upsertAccounts(List<AccountDto> items);
  Future<List<SubscriptionDto>> upsertSubscriptions(
    List<SubscriptionDto> items,
  );

  Future<List<CustomPlatformDto>> fetchCustomPlatforms({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  });
  Future<List<AccountDto>> fetchAccounts({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  });
  Future<List<SubscriptionDto>> fetchSubscriptions({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  });

  SyncRealtimeSubscription subscribeChanges({
    required String userId,
    required void Function(SyncTable table) onChange,
  });
}

enum SyncFailureKind { offline, cloudUnavailable, authExpired, error }

class SyncRemoteException implements Exception {
  const SyncRemoteException({
    required this.kind,
    required this.message,
    this.statusCode,
  });

  final SyncFailureKind kind;
  final String message;
  final int? statusCode;

  @override
  String toString() =>
      'SyncRemoteException($kind, status=$statusCode): ${LogRedactor.redact(message)}';
}

class ClassifiedSyncFailure {
  const ClassifiedSyncFailure(
    this.kind, {
    required this.logMessage,
    required this.userMessage,
  });

  final SyncFailureKind kind;

  /// Redacted diagnostic detail for local logging only (never shown in UI).
  final String logMessage;

  /// Concise localized Chinese message safe for UI (`SyncState.error`).
  final String userMessage;
}

const _defaultSyncErrorUserMessage = '同步失败，请稍后重试';

/// Classifies remote/network/auth errors during `syncNow()` into:
/// - `offline` (device has no network / transport error),
/// - `cloudUnavailable` (network reachable, Supabase paused or 5xx),
/// - `authExpired` (session expired -> `signedOut`),
/// - `error` (other PostgREST/API error, with localized Chinese [userMessage]
///   and redacted [logMessage]).
ClassifiedSyncFailure classifySyncError(Object error) {
  if (error is SyncRemoteException) {
    return ClassifiedSyncFailure(
      error.kind,
      logMessage: _sanitize(error.message),
      userMessage: switch (error.kind) {
        SyncFailureKind.offline => '网络不可用',
        SyncFailureKind.cloudUnavailable => '云端暂时不可用',
        SyncFailureKind.authExpired => '登录状态已过期，请重新登录',
        SyncFailureKind.error => _defaultSyncErrorUserMessage,
      },
    );
  }
  if (_isTransportOffline(error)) {
    return ClassifiedSyncFailure(
      SyncFailureKind.offline,
      logMessage: _sanitize('$error'),
      userMessage: '网络不可用',
    );
  }
  if (error is AuthRetryableFetchException) {
    final code = int.tryParse(error.statusCode ?? '');
    if (_isCloudUnavailableStatus(code)) {
      return ClassifiedSyncFailure(
        SyncFailureKind.cloudUnavailable,
        logMessage: _sanitize(error.message),
        userMessage: '云端暂时不可用',
      );
    }
    return ClassifiedSyncFailure(
      SyncFailureKind.offline,
      logMessage: _sanitize(error.message),
      userMessage: '网络不可用',
    );
  }
  if (error is AuthException) {
    final code = int.tryParse(error.statusCode ?? '');
    final msgLower = error.message.toLowerCase();
    if (_isCloudUnavailableStatus(code)) {
      return ClassifiedSyncFailure(
        SyncFailureKind.cloudUnavailable,
        logMessage: _sanitize(error.message),
        userMessage: '云端暂时不可用',
      );
    }
    if (code == 401 ||
        error.code == 'refresh_token_not_found' ||
        error.code == 'session_expired' ||
        error.code == 'bad_jwt' ||
        msgLower.contains('jwt expired')) {
      return ClassifiedSyncFailure(
        SyncFailureKind.authExpired,
        logMessage: _sanitize(error.message),
        userMessage: '登录状态已过期，请重新登录',
      );
    }
    return ClassifiedSyncFailure(
      SyncFailureKind.error,
      logMessage: _sanitize(error.message),
      userMessage: _defaultSyncErrorUserMessage,
    );
  }
  if (error is PostgrestException) {
    final code = int.tryParse(error.code ?? '');
    final pgCode = error.code?.toUpperCase();
    final msgLower = error.message.toLowerCase();
    if (_isCloudUnavailableStatus(code) ||
        pgCode == 'PGRST000' ||
        pgCode == 'PGRST001' ||
        pgCode == 'PGRST003') {
      return ClassifiedSyncFailure(
        SyncFailureKind.cloudUnavailable,
        logMessage: _sanitize('${error.code}: ${error.message}'),
        userMessage: '云端暂时不可用',
      );
    }
    if (code == 401 ||
        pgCode == 'PGRST301' ||
        pgCode == 'PGRST302' ||
        pgCode == 'PGRST303' ||
        msgLower.contains('jwt expired')) {
      return ClassifiedSyncFailure(
        SyncFailureKind.authExpired,
        logMessage: _sanitize('${error.code}: ${error.message}'),
        userMessage: '登录状态已过期，请重新登录',
      );
    }
    return ClassifiedSyncFailure(
      SyncFailureKind.error,
      logMessage: _sanitize('${error.code}: ${error.message}'),
      userMessage: _defaultSyncErrorUserMessage,
    );
  }
  return ClassifiedSyncFailure(
    SyncFailureKind.error,
    logMessage: _sanitize('$error'),
    userMessage: _defaultSyncErrorUserMessage,
  );
}

/// Maps Supabase / transport / validation errors raised during `sendOtp()` and
/// `verifyOtp()` to [SyncAuthException] (§13, §16.12 — no raw error message).
SyncAuthException mapSyncAuthError(Object error) {
  if (error is SyncAuthException) return error;
  if (error is SyncRemoteException) {
    return switch (error.kind) {
      SyncFailureKind.offline => const SyncAuthException(
        SyncAuthErrorKind.network,
      ),
      SyncFailureKind.cloudUnavailable => const SyncAuthException(
        SyncAuthErrorKind.cloudUnavailable,
      ),
      SyncFailureKind.authExpired => const SyncAuthException(
        SyncAuthErrorKind.invalidOrExpiredOtp,
      ),
      SyncFailureKind.error => const SyncAuthException(
        SyncAuthErrorKind.unknown,
      ),
    };
  }
  if (_isTransportOffline(error)) {
    return const SyncAuthException(SyncAuthErrorKind.network);
  }
  if (error is AuthRetryableFetchException) {
    final status = int.tryParse(error.statusCode ?? '');
    if (_isCloudUnavailableStatus(status)) {
      return const SyncAuthException(SyncAuthErrorKind.cloudUnavailable);
    }
    return const SyncAuthException(SyncAuthErrorKind.network);
  }
  if (error is AuthException) {
    final status = int.tryParse(error.statusCode ?? '');
    final code = (error.code ?? '').toLowerCase();
    final msgLower = error.message.toLowerCase();

    if (_isCloudUnavailableStatus(status)) {
      return const SyncAuthException(SyncAuthErrorKind.cloudUnavailable);
    }
    if (status == 429 ||
        code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        msgLower.contains('rate limit') ||
        msgLower.contains('security purposes')) {
      return SyncAuthException(
        SyncAuthErrorKind.rateLimited,
        retryAfter: _parseRetryAfter(error.message),
      );
    }
    if (code == 'email_address_invalid' ||
        (code == 'validation_failed' && msgLower.contains('email')) ||
        msgLower.contains('invalid email') ||
        msgLower.contains('unable to validate email')) {
      return const SyncAuthException(SyncAuthErrorKind.invalidEmail);
    }
    if (code == 'otp_expired' ||
        code == 'otp_disabled' ||
        code == 'token_expired' ||
        code == 'invalid_grant' ||
        // Sign-in link from an older email, or opened on another device.
        code == 'flow_state_not_found' ||
        code == 'flow_state_expired' ||
        code == 'bad_code_verifier' ||
        msgLower.contains('code verifier') ||
        msgLower.contains('token has expired') ||
        msgLower.contains('expired or is invalid') ||
        msgLower.contains('invalid otp')) {
      return const SyncAuthException(SyncAuthErrorKind.invalidOrExpiredOtp);
    }
    return const SyncAuthException(SyncAuthErrorKind.unknown);
  }
  return const SyncAuthException(SyncAuthErrorKind.unknown);
}

bool _isTransportOffline(Object error) =>
    error is SocketException ||
    error is HandshakeException ||
    error is HttpException ||
    error is TimeoutException ||
    error.runtimeType.toString().contains('ClientException');

bool _isCloudUnavailableStatus(int? statusCode) {
  if (statusCode == null) return false;
  return statusCode == 502 ||
      statusCode == 503 ||
      statusCode == 504 ||
      statusCode == 540 ||
      (statusCode >= 520 && statusCode <= 530);
}

Duration? _parseRetryAfter(String message) {
  final match = RegExp(
    r'(\d+)\s*(?:second|sec|s\b)',
    caseSensitive: false,
  ).firstMatch(message);
  if (match == null) return null;
  final seconds = int.tryParse(match.group(1)!);
  if (seconds == null || seconds <= 0) return null;
  return Duration(seconds: seconds);
}

String _sanitize(String raw) {
  final redacted = LogRedactor.redact(raw).trim();
  if (redacted.isEmpty) return 'Sync failed';
  return redacted.length > 160 ? '${redacted.substring(0, 160)}…' : redacted;
}
