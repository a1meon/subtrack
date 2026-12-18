import 'package:flutter/foundation.dart';

/// Normalizes [rawOrigin] to a canonical `https://host` (for port 443/default)
/// or `https://host:port` origin string.
///
/// Returns `null` for non-HTTPS schemes, empty/malformed hosts, user-info,
/// whitespace, or invalid ports.
String? normalizeCanonicalOrigin(String rawOrigin) {
  final trimmed = rawOrigin.trim();
  if (trimmed.isEmpty || trimmed.contains(RegExp(r'\s'))) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null) return null;
  if (uri.scheme.toLowerCase() != 'https') return null;
  if (uri.userInfo.isNotEmpty) return null;
  final host = uri.host.trim().toLowerCase();
  if (host.isEmpty || host.contains('/') || host.contains('@')) return null;
  if (uri.hasPort) {
    final port = uri.port;
    if (port == 0 || port == 443) return 'https://$host';
    if (port < 1 || port > 65535) return null;
    return 'https://$host:$port';
  }
  return 'https://$host';
}

/// Non-secret metadata for a credential stored in the device-only Keychain.
///
/// Never synced to Supabase and never persisted to Drift sync tables.
@immutable
final class SavedCredentialMeta {
  const SavedCredentialMeta({
    required this.id,
    required this.origin,
    required this.username,
    this.accountId,
    required this.updatedAt,
  });

  final String id;

  /// Canonical `https://host[:port]` origin derived natively from WebKit.
  final String origin;

  /// Login identifier (email / username / phone).
  final String username;

  /// Optional local `Account.id` associated with this login credential.
  final String? accountId;

  /// UTC timestamp of the last save or password update.
  final DateTime updatedAt;

  SavedCredentialMeta copyWith({
    String? id,
    String? origin,
    String? username,
    String? accountId,
    bool clearAccountId = false,
    DateTime? updatedAt,
  }) => SavedCredentialMeta(
    id: id ?? this.id,
    origin: origin ?? this.origin,
    username: username ?? this.username,
    accountId: clearAccountId ? null : (accountId ?? this.accountId),
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SavedCredentialMeta &&
          other.id == id &&
          other.origin == origin &&
          other.username == username &&
          other.accountId == accountId &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, origin, username, accountId, updatedAt);

  @override
  String toString() =>
      'SavedCredentialMeta(id: $id, origin: $origin, '
      'accountId: $accountId, updatedAt: ${updatedAt.toIso8601String()})';
}

/// Full credential retrieved from the device-only Keychain for controlled
/// autofill.
///
/// [toString] always masks [password] so plaintext secrets never leak into logs
/// or exception diagnostics.
@immutable
final class CredentialSecret {
  const CredentialSecret({required this.meta, required this.password});

  final SavedCredentialMeta meta;
  final String password;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CredentialSecret &&
          other.meta == meta &&
          other.password == password;

  @override
  int get hashCode => Object.hash(meta, password);

  @override
  String toString() => 'CredentialSecret(meta: $meta, password: ***)';
}

/// Thrown when the on-device Keychain is unavailable and a mutation cannot be
/// performed securely (never falls back to plaintext storage).
final class CredentialVaultUnavailableException implements Exception {
  const CredentialVaultUnavailableException([
    this.message = 'Device Keychain is unavailable',
  ]);

  final String message;

  @override
  String toString() => 'CredentialVaultUnavailableException: $message';
}

/// Device-local Keychain vault for web-login credentials (V2 §13).
///
/// Backed exclusively by `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` on
/// iOS/macOS; never syncs to iCloud Keychain, Supabase, or Drift tables, and
/// never falls back to plaintext preferences.
abstract interface class CredentialVault {
  /// Returns `true` when the device Keychain can securely store credentials.
  /// When `false`, callers must disable credential saving without falling back
  /// to plaintext storage.
  Future<bool> isAvailable();

  /// Emits all saved credential metadata (newest first), updating on changes.
  Stream<List<SavedCredentialMeta>> watchAll();

  /// Returns all saved credential metadata (newest first).
  Future<List<SavedCredentialMeta>> listAll();

  /// Returns saved credential metadata matching exact canonical [origin].
  ///
  /// When [preferredAccountId] is given, credentials bound to that account are
  /// ordered first, followed by remaining same-origin credentials newest first.
  Future<List<SavedCredentialMeta>> listForOrigin(
    String origin, {
    String? preferredAccountId,
  });

  /// Selects a single credential for automatic filling on [origin]:
  /// 1. Prefers the most recently updated credential bound to [accountId] on
  ///    the exact same canonical [origin].
  /// 2. Otherwise, if there is **exactly one** saved credential for [origin],
  ///    returns that credential.
  /// 3. If zero or multiple unmatched credentials exist for [origin], returns
  ///    `null` so the UI can offer an explicit switcher without guessing.
  Future<CredentialSecret?> readForAutoFill({
    required String origin,
    String? accountId,
  });

  /// Reads a specific credential by [credentialId] only if its stored origin
  /// strictly equals canonical [expectedOrigin]; otherwise returns `null`.
  Future<CredentialSecret?> readById(
    String credentialId, {
    required String expectedOrigin,
  });

  /// Saves or updates a credential keyed uniquely by `(origin, username)`.
  ///
  /// Throws [ArgumentError] for invalid/non-HTTPS [origin] or empty
  /// [username]/[password], and [CredentialVaultUnavailableException] if the
  /// device Keychain is unavailable.
  Future<SavedCredentialMeta> saveOrUpdate({
    required String origin,
    required String username,
    required String password,
    String? accountId,
  });

  /// Deletes one saved credential by [credentialId].
  Future<void> delete(String credentialId);

  /// Deletes all saved credentials stored by this vault on the device.
  Future<void> deleteAll();
}
