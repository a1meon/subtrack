import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/keychain_credential_vault.dart';
import 'package:subtrack/data/local/keychain_direct_secret_vault.dart';
import 'package:subtrack/data/repositories/direct_secret_vault.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_direct_secret_vault.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';

class _FakeKeychainBackend implements KeychainSecretBackend {
  final Map<String, String> items = {};
  bool available = true;
  Object? failWith;

  void _maybeThrow() {
    final err = failWith;
    if (err != null) throw err;
  }

  @override
  Future<bool> isAvailable() async {
    _maybeThrow();
    return available;
  }

  @override
  Future<String?> readSecret(String key) async {
    _maybeThrow();
    return items[key];
  }

  @override
  Future<void> writeSecret(String key, String value) async {
    _maybeThrow();
    items[key] = value;
  }

  @override
  Future<void> deleteSecret(String key) async {
    _maybeThrow();
    items.remove(key);
  }

  @override
  Future<void> deleteAllSecrets() async {
    _maybeThrow();
    items.clear();
  }
}

void main() {
  void runContract(String name, DirectSecretVault Function() buildVault) {
    group(name, () {
      test(
        'write, read, overwrite, and delete secrets by account and channel',
        () async {
          final vault = buildVault();
          expect(await vault.isAvailable(), isTrue);
          expect(
            await vault.readSecret(accountId: 'acc-1', channel: 'sub_url'),
            isNull,
          );

          await vault.writeSecret(
            accountId: 'acc-1',
            channel: 'sub_url',
            secret: 'https://sub.example.com/api/v1/client/subscribe?token=abc',
          );
          await vault.writeSecret(
            accountId: 'acc-1',
            channel: 'api_key',
            secret: 'sk-test-deepseek-secret',
          );

          expect(
            await vault.readSecret(accountId: 'acc-1', channel: 'sub_url'),
            'https://sub.example.com/api/v1/client/subscribe?token=abc',
          );
          expect(
            await vault.readSecret(accountId: 'acc-1', channel: 'api_key'),
            'sk-test-deepseek-secret',
          );

          await vault.deleteSecret(accountId: 'acc-1', channel: 'sub_url');
          expect(
            await vault.readSecret(accountId: 'acc-1', channel: 'sub_url'),
            isNull,
          );
          expect(
            await vault.readSecret(accountId: 'acc-1', channel: 'api_key'),
            'sk-test-deepseek-secret',
          );
        },
      );

      test('rejects blank secret', () async {
        final vault = buildVault();
        await expectLater(
          vault.writeSecret(
            accountId: 'acc-1',
            channel: 'api_key',
            secret: '   ',
          ),
          throwsArgumentError,
        );
      });
    });
  }

  runContract('InMemoryDirectSecretVault', InMemoryDirectSecretVault.new);
  runContract(
    'KeychainDirectSecretVault',
    () => KeychainDirectSecretVault(backend: _FakeKeychainBackend()),
  );

  group('KeychainDirectSecretVault isolation & unavailability', () {
    test('uses isolated direct.v1 prefix and survives KeychainCredentialVault.deleteAll()', () async {
      final backend = _FakeKeychainBackend();
      final directVault = KeychainDirectSecretVault(backend: backend);
      final webVault = KeychainCredentialVault(
        clock: FixedClock(DateTime.utc(2026, 12, 17)),
        backend: backend,
      );
      addTearDown(webVault.dispose);

      await webVault.saveOrUpdate(
        origin: 'https://chatgpt.com',
        username: 'user@example.com',
        password: 'web-password',
      );
      await directVault.writeSecret(
        accountId: 'acc-ds',
        channel: 'api_key',
        secret: 'sk-keep-me-intact',
      );

      expect(backend.items.keys, contains('direct.v1.api_key.acc-ds'));

      // Clearing all web autofill credentials must NOT wipe L1 direct secrets.
      await webVault.deleteAll();
      expect(await webVault.listAll(), isEmpty);
      expect(
        await directVault.readSecret(accountId: 'acc-ds', channel: 'api_key'),
        'sk-keep-me-intact',
      );
    });

    test(
      'refuses write with zero plaintext fallback when Keychain is unavailable',
      () async {
        final backend = _FakeKeychainBackend()
          ..failWith = PlatformException(
            code: 'keychainUnavailable',
            message: 'OSStatus -34018',
          );
        final vault = KeychainDirectSecretVault(backend: backend);

        expect(await vault.isAvailable(), isFalse);
        expect(
          await vault.readSecret(accountId: 'acc-1', channel: 'api_key'),
          isNull,
        );
        await expectLater(
          vault.writeSecret(
            accountId: 'acc-1',
            channel: 'api_key',
            secret: 'sk-never-leak-this-secret',
          ),
          throwsA(
            isA<DirectSecretVaultUnavailableException>().having(
              (e) => e.toString(),
              'toString',
              isNot(contains('sk-never-leak')),
            ),
          ),
        );
        expect(backend.items, isEmpty);
      },
    );
  });
}
