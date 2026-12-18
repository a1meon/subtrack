import '../direct_secret_vault.dart';

/// In-memory [DirectSecretVault] for fake-data mode and unit tests.
class InMemoryDirectSecretVault implements DirectSecretVault {
  InMemoryDirectSecretVault({this.available = true});

  bool available;
  final Map<(String, String), String> _secrets = {};

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> readSecret({
    required String accountId,
    required String channel,
  }) async {
    if (!available) return null;
    return _secrets[(channel.trim(), accountId.trim())];
  }

  @override
  Future<void> writeSecret({
    required String accountId,
    required String channel,
    required String secret,
  }) async {
    final trimmed = secret.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('secret must not be empty');
    }
    if (!available) {
      throw const DirectSecretVaultUnavailableException();
    }
    _secrets[(channel.trim(), accountId.trim())] = trimmed;
  }

  @override
  Future<void> deleteSecret({
    required String accountId,
    required String channel,
  }) async {
    if (!available) return;
    _secrets.remove((channel.trim(), accountId.trim()));
  }
}
