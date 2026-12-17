/// Typed error categories thrown by [SyncService.sendOtp] and
/// [SyncService.verifyOtp] (docs/architecture.md §13, §16.12).
enum SyncAuthErrorKind {
  /// Email address is empty or malformed.
  invalidEmail,

  /// OTP code is wrong or has expired.
  invalidOrExpiredOtp,

  /// Too many OTP send/verify attempts in a short window.
  rateLimited,

  /// Device cannot reach the auth endpoint.
  network,

  /// Cloud project is paused or temporarily unreachable (§5).
  cloudUnavailable,

  /// Supabase configuration is absent; app is running in local-only mode.
  notConfigured,

  /// Unclassified error; UI shows a generic message without raw details.
  unknown,
}

/// Exception thrown by [SyncService.sendOtp] and [SyncService.verifyOtp].
///
/// Intentionally carries no raw error message or user credentials so sensitive
/// details cannot leak into logs or UI (§12).
class SyncAuthException implements Exception {
  const SyncAuthException(this.kind, {this.retryAfter});

  final SyncAuthErrorKind kind;

  /// Optional server-suggested cooldown before retrying (e.g. rate limit).
  final Duration? retryAfter;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncAuthException &&
          kind == other.kind &&
          retryAfter == other.retryAfter;

  @override
  int get hashCode => Object.hash(kind, retryAfter);

  @override
  String toString() => retryAfter == null
      ? 'SyncAuthException(${kind.name})'
      : 'SyncAuthException(${kind.name}, retryAfter: $retryAfter)';
}
