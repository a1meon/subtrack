/// Exception thrown when an L1 direct-read secret write is requested while the
/// on-device OS Keychain is unavailable. Never falls back to plaintext storage
/// and never includes any secret value.
class DirectSecretVaultUnavailableException implements Exception {
  const DirectSecretVaultUnavailableException([
    this.message = '本机钥匙串当前不可用，无法保存私密链接或 API 密钥',
  ]);

  final String message;

  @override
  String toString() => 'DirectSecretVaultUnavailableException: $message';
}

/// L1 direct-read secret store (VPN subscription URLs / DeepSeek API keys),
/// stored exclusively in the local OS Keychain (`ThisDeviceOnly`,
/// `kSecAttrSynchronizable = false`, zero cloud sync, zero plaintext fallback;
/// docs/architecture.md §13.2.4).
abstract interface class DirectSecretVault {
  Future<bool> isAvailable();

  Future<String?> readSecret({
    required String accountId,
    required String channel,
  });

  Future<void> writeSecret({
    required String accountId,
    required String channel,
    required String secret,
  });

  Future<void> deleteSecret({
    required String accountId,
    required String channel,
  });
}
