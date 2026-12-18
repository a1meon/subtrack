import 'package:flutter/services.dart';

import '../../shared/app_logger.dart';
import '../repositories/direct_secret_vault.dart';
import 'keychain_credential_vault.dart';

/// Native Darwin Keychain implementation of [DirectSecretVault]
/// (docs/architecture.md §13.2.4).
///
/// Reuses `session_webview`'s `KeychainVaultClient` (`KeychainStore.swift`),
/// inheriting both `kSecAttrSynchronizable = false` (`ThisDeviceOnly`) and the
/// macOS unsigned `-34018` fallback to the standard login Keychain with zero
/// plaintext file/SQLite fallback.
///
/// Uses an isolated `direct.v1.<channel>.<accountId>` key prefix so L1 direct
/// secrets (VPN subscription URLs, DeepSeek API keys) are strictly partitioned
/// from WebView autofill credentials (`index.v1`, `secret.v1.<id>`).
class KeychainDirectSecretVault implements DirectSecretVault {
  KeychainDirectSecretVault({KeychainSecretBackend? backend})
    : _backend = backend ?? NativeKeychainSecretBackend();

  static const String keyPrefix = 'direct.v1.';
  static final RegExp _safeSegment = RegExp(r'^[A-Za-z0-9._-]+$');

  final KeychainSecretBackend _backend;

  /// Builds the isolated Keychain account key for ([accountId], [channel]).
  static String storageKey({
    required String accountId,
    required String channel,
  }) {
    final cleanChannel = _validateSegment(channel, 'channel');
    final cleanAccount = _validateSegment(accountId, 'accountId');
    return '$keyPrefix$cleanChannel.$cleanAccount';
  }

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
  Future<String?> readSecret({
    required String accountId,
    required String channel,
  }) async {
    final key = storageKey(accountId: accountId, channel: channel);
    if (!await isAvailable()) return null;
    try {
      final raw = await _backend.readSecret(key);
      if (raw == null || raw.isEmpty) return null;
      return raw;
    } on PlatformException catch (e) {
      appLogger.w('DirectSecretVault Keychain read failed (${e.code})');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> writeSecret({
    required String accountId,
    required String channel,
    required String secret,
  }) async {
    final key = storageKey(accountId: accountId, channel: channel);
    final trimmed = secret.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('secret must not be empty');
    }
    if (!await isAvailable()) {
      throw const DirectSecretVaultUnavailableException();
    }
    try {
      await _backend.writeSecret(key, trimmed);
    } on PlatformException catch (e) {
      appLogger.w('DirectSecretVault Keychain write failed (${e.code})');
      throw DirectSecretVaultUnavailableException('本机钥匙串写入失败（${e.code}）');
    } on MissingPluginException {
      throw const DirectSecretVaultUnavailableException();
    }
  }

  @override
  Future<void> deleteSecret({
    required String accountId,
    required String channel,
  }) async {
    final key = storageKey(accountId: accountId, channel: channel);
    if (!await isAvailable()) return;
    try {
      await _backend.deleteSecret(key);
    } on PlatformException catch (e) {
      appLogger.w('DirectSecretVault Keychain delete failed (${e.code})');
    } on MissingPluginException {
      // Keychain unavailable on unsupported platforms.
    }
  }

  static String _validateSegment(String value, String name) {
    final trimmed = value.trim();
    if (trimmed.isEmpty ||
        trimmed.length > 128 ||
        !_safeSegment.hasMatch(trimmed)) {
      throw ArgumentError.value(
        value,
        name,
        'must be 1..128 alphanumeric/._- characters',
      );
    }
    return trimmed;
  }
}
