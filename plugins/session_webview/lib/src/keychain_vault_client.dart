import 'package:flutter/foundation.dart';

import 'messages.g.dart';

/// Thin Dart client for the native Darwin `ThisDeviceOnly` Keychain vault
/// exposed by `session_webview` (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`,
/// `kSecAttrSynchronizable = false`).
class KeychainVaultClient {
  KeychainVaultClient({@visibleForTesting KeychainVaultHostApi? api})
    : _api = api ?? KeychainVaultHostApi();

  final KeychainVaultHostApi _api;

  /// Returns `true` when the native Data Protection Keychain is available.
  Future<bool> isAvailable() => _api.isAvailable();

  /// Reads the UTF-8 secret stored for [key], or `null` when absent.
  Future<String?> readSecret(String key) => _api.readSecret(key);

  /// Writes [value] for [key] into the on-device Keychain.
  Future<void> writeSecret(String key, String value) =>
      _api.writeSecret(key, value);

  /// Deletes the secret stored for [key] (no-op when absent).
  Future<void> deleteSecret(String key) => _api.deleteSecret(key);

  /// Deletes every secret stored by this vault service on the device.
  Future<void> deleteAllSecrets() => _api.deleteAllSecrets();
}
