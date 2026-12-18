import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:session_webview/session_webview.dart';
import 'package:uuid/uuid.dart';

import '../../domain/services/clock.dart';
import '../../shared/app_logger.dart';
import '../repositories/credential_vault.dart';

/// Minimal secret-store backend interface so [KeychainCredentialVault] can be
/// unit-tested without a live Darwin Keychain host.
abstract interface class KeychainSecretBackend {
  Future<bool> isAvailable();
  Future<String?> readSecret(String key);
  Future<void> writeSecret(String key, String value);
  Future<void> deleteSecret(String key);
  Future<void> deleteAllSecrets();
}

/// Production [KeychainSecretBackend] backed by `session_webview`'s native
/// Darwin `KeychainVaultHostApi` (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`,
/// `kSecAttrSynchronizable = false`).
class NativeKeychainSecretBackend implements KeychainSecretBackend {
  NativeKeychainSecretBackend([KeychainVaultClient? client])
    : _client = client ?? KeychainVaultClient();

  final KeychainVaultClient _client;

  @override
  Future<bool> isAvailable() => _client.isAvailable();

  @override
  Future<String?> readSecret(String key) => _client.readSecret(key);

  @override
  Future<void> writeSecret(String key, String value) =>
      _client.writeSecret(key, value);

  @override
  Future<void> deleteSecret(String key) => _client.deleteSecret(key);

  @override
  Future<void> deleteAllSecrets() => _client.deleteAllSecrets();
}

/// On-device Keychain implementation of [CredentialVault].
///
/// Stores both the metadata index and per-credential secrets exclusively in
/// the Darwin Data Protection Keychain with `ThisDeviceOnly` accessibility.
/// Never falls back to `SharedPreferences`, Drift, or plaintext files, and
/// never logs plaintext passwords.
class KeychainCredentialVault implements CredentialVault {
  KeychainCredentialVault({
    required this._clock,
    KeychainSecretBackend? backend,
    this._uuid = const Uuid(),
  }) : _backend = backend ?? NativeKeychainSecretBackend();

  static const _indexKey = 'index.v1';
  static String _secretKey(String id) => 'secret.v1.$id';

  final Clock _clock;
  final KeychainSecretBackend _backend;
  final Uuid _uuid;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  bool _disposed = false;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _backend.isAvailable();
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Stream<List<SavedCredentialMeta>> watchAll() {
    late final StreamController<List<SavedCredentialMeta>> controller;
    StreamSubscription<void>? sub;

    Future<void> emitCurrent() async {
      final list = await listAll();
      if (!controller.isClosed) {
        controller.add(list);
      }
    }

    controller = StreamController<List<SavedCredentialMeta>>(
      onListen: () {
        unawaited(emitCurrent());
        sub = _changes.stream.listen((_) => unawaited(emitCurrent()));
      },
      onCancel: () {
        unawaited(sub?.cancel());
      },
    );
    return controller.stream;
  }

  @override
  Future<List<SavedCredentialMeta>> listAll() async {
    final entries = await _readIndexSafe();
    entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List.unmodifiable(entries);
  }

  @override
  Future<List<SavedCredentialMeta>> listForOrigin(
    String origin, {
    String? preferredAccountId,
  }) async {
    final canonical = normalizeCanonicalOrigin(origin);
    if (canonical == null) return const [];
    final all = await _readIndexSafe();
    final matches = [
      for (final e in all)
        if (e.origin == canonical) e,
    ];
    matches.sort((a, b) {
      if (preferredAccountId != null) {
        final aPreferred = a.accountId == preferredAccountId;
        final bPreferred = b.accountId == preferredAccountId;
        if (aPreferred != bPreferred) return aPreferred ? -1 : 1;
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return List.unmodifiable(matches);
  }

  @override
  Future<CredentialSecret?> readForAutoFill({
    required String origin,
    String? accountId,
  }) async {
    final canonical = normalizeCanonicalOrigin(origin);
    if (canonical == null) return null;
    final candidates = await listForOrigin(
      canonical,
      preferredAccountId: accountId,
    );
    if (candidates.isEmpty) return null;

    SavedCredentialMeta? chosen;
    if (accountId != null) {
      for (final c in candidates) {
        if (c.accountId == accountId) {
          chosen = c;
          break;
        }
      }
    }
    if (chosen == null && candidates.length == 1) {
      chosen = candidates.single;
    }
    if (chosen == null) return null;

    return readById(chosen.id, expectedOrigin: canonical);
  }

  @override
  Future<CredentialSecret?> readById(
    String credentialId, {
    required String expectedOrigin,
  }) async {
    final canonicalExpected = normalizeCanonicalOrigin(expectedOrigin);
    if (canonicalExpected == null) return null;
    final entries = await _readIndexSafe();
    SavedCredentialMeta? meta;
    for (final e in entries) {
      if (e.id == credentialId) {
        meta = e;
        break;
      }
    }
    if (meta == null || meta.origin != canonicalExpected) {
      return null;
    }
    try {
      final raw = await _backend.readSecret(_secretKey(meta.id));
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) return null;
      final storedOrigin = decoded['origin'];
      final password = decoded['password'];
      if (storedOrigin is! String ||
          normalizeCanonicalOrigin(storedOrigin) != canonicalExpected ||
          password is! String ||
          password.isEmpty) {
        return null;
      }
      return CredentialSecret(meta: meta, password: password);
    } on PlatformException catch (e) {
      appLogger.w('Keychain read failed: ${e.code}');
      return null;
    } on MissingPluginException {
      return null;
    } on FormatException {
      appLogger.w(
        'Keychain secret payload malformed for credential ${meta.id}',
      );
      return null;
    }
  }

  @override
  Future<SavedCredentialMeta> saveOrUpdate({
    required String origin,
    required String username,
    required String password,
    String? accountId,
  }) async {
    final canonical = normalizeCanonicalOrigin(origin);
    if (canonical == null) {
      throw ArgumentError.value(
        origin,
        'origin',
        'Must be a valid HTTPS origin',
      );
    }
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty) {
      throw ArgumentError.value(username, 'username', 'Must not be empty');
    }
    if (password.isEmpty) {
      throw ArgumentError('password must not be empty');
    }
    if (!await isAvailable()) {
      throw const CredentialVaultUnavailableException();
    }

    try {
      final entries = await _readIndexOrThrow();
      final now = _clock.now().toUtc();
      final lowerUser = cleanUsername.toLowerCase();
      final existingIndex = entries.indexWhere(
        (e) => e.origin == canonical && e.username.toLowerCase() == lowerUser,
      );

      final SavedCredentialMeta saved;
      if (existingIndex >= 0) {
        final existing = entries[existingIndex];
        saved = existing.copyWith(
          username: cleanUsername,
          accountId: accountId ?? existing.accountId,
          updatedAt: now,
        );
        entries[existingIndex] = saved;
      } else {
        saved = SavedCredentialMeta(
          id: _uuid.v4(),
          origin: canonical,
          username: cleanUsername,
          accountId: accountId,
          updatedAt: now,
        );
        entries.add(saved);
      }

      await _backend.writeSecret(
        _secretKey(saved.id),
        jsonEncode(<String, Object?>{
          'origin': saved.origin,
          'username': saved.username,
          'password': password,
        }),
      );
      await _writeIndex(entries);
      _notifyChanged();
      return saved;
    } on PlatformException catch (e) {
      appLogger.w('Keychain write failed: ${e.code}');
      throw CredentialVaultUnavailableException(
        'Keychain write failed (${e.code})',
      );
    } on MissingPluginException {
      throw const CredentialVaultUnavailableException();
    }
  }

  @override
  Future<void> delete(String credentialId) async {
    if (!await isAvailable()) return;
    try {
      final entries = await _readIndexOrThrow();
      final before = entries.length;
      entries.removeWhere((e) => e.id == credentialId);
      await _backend.deleteSecret(_secretKey(credentialId));
      if (entries.length != before) {
        await _writeIndex(entries);
        _notifyChanged();
      }
    } on PlatformException catch (e) {
      appLogger.w('Keychain delete failed: ${e.code}');
    } on MissingPluginException {
      // Keychain unavailable on unsupported platforms.
    }
  }

  @override
  Future<void> deleteAll() async {
    if (!await isAvailable()) return;
    try {
      // Delete only web autofill credential entries (`secret.v1.*` + `index.v1`)
      // so sibling Keychain namespaces (e.g. `direct.v1.*` L1 secrets) are
      // preserved intact.
      final entries = await _readIndexSafe();
      for (final entry in entries) {
        await _backend.deleteSecret(_secretKey(entry.id));
      }
      await _backend.deleteSecret(_indexKey);
      _notifyChanged();
    } on PlatformException catch (e) {
      appLogger.w('Keychain deleteAll failed: ${e.code}');
    } on MissingPluginException {
      // Keychain unavailable on unsupported platforms.
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _changes.close();
  }

  void _notifyChanged() {
    if (!_disposed && !_changes.isClosed) {
      _changes.add(null);
    }
  }

  Future<List<SavedCredentialMeta>> _readIndexSafe() async {
    try {
      return await _readIndexOrThrow();
    } on PlatformException catch (e) {
      appLogger.w('Keychain index read failed: ${e.code}');
      return <SavedCredentialMeta>[];
    } on MissingPluginException {
      return <SavedCredentialMeta>[];
    }
  }

  Future<List<SavedCredentialMeta>> _readIndexOrThrow() async {
    final raw = await _backend.readSecret(_indexKey);
    if (raw == null || raw.isEmpty) return <SavedCredentialMeta>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <SavedCredentialMeta>[];
      final result = <SavedCredentialMeta>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final id = item['id'];
        final origin = item['origin'];
        final username = item['username'];
        final accountId = item['accountId'];
        final updatedAtRaw = item['updatedAt'];
        if (id is! String ||
            origin is! String ||
            username is! String ||
            updatedAtRaw is! String) {
          continue;
        }
        final canonical = normalizeCanonicalOrigin(origin);
        final updatedAt = DateTime.tryParse(updatedAtRaw)?.toUtc();
        if (canonical == null || updatedAt == null) continue;
        result.add(
          SavedCredentialMeta(
            id: id,
            origin: canonical,
            username: username,
            accountId: accountId is String ? accountId : null,
            updatedAt: updatedAt,
          ),
        );
      }
      return result;
    } on FormatException {
      appLogger.w(
        'Keychain credential index malformed; ignoring corrupted index',
      );
      return <SavedCredentialMeta>[];
    }
  }

  Future<void> _writeIndex(List<SavedCredentialMeta> entries) async {
    final payload = [
      for (final e in entries)
        <String, Object?>{
          'id': e.id,
          'origin': e.origin,
          'username': e.username,
          'accountId': e.accountId,
          'updatedAt': e.updatedAt.toUtc().toIso8601String(),
        },
    ];
    await _backend.writeSecret(_indexKey, jsonEncode(payload));
  }
}
