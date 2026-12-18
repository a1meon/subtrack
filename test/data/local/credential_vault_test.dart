import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/keychain_credential_vault.dart';
import 'package:subtrack/data/repositories/credential_vault.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_credential_vault.dart';
import 'package:subtrack/domain/services/clock.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

class _FakeClock implements Clock {
  _FakeClock(this.current);
  DateTime current;

  @override
  DateTime now() => current;

  @override
  LocalDate today() => LocalDate(current.year, current.month, current.day);
}

class _FakeKeychainBackend implements KeychainSecretBackend {
  final Map<String, String> items = {};
  bool available = true;
  Object? failWith;

  @override
  Future<bool> isAvailable() async {
    if (failWith != null) throw failWith!;
    return available;
  }

  @override
  Future<String?> readSecret(String key) async {
    if (failWith != null) throw failWith!;
    return items[key];
  }

  @override
  Future<void> writeSecret(String key, String value) async {
    if (failWith != null) throw failWith!;
    items[key] = value;
  }

  @override
  Future<void> deleteSecret(String key) async {
    if (failWith != null) throw failWith!;
    items.remove(key);
  }

  @override
  Future<void> deleteAllSecrets() async {
    if (failWith != null) throw failWith!;
    items.clear();
  }
}

void main() {
  group('normalizeCanonicalOrigin', () {
    test('normalizes https origins and rejects insecure or malformed ones', () {
      expect(
        normalizeCanonicalOrigin('https://ChatGPT.COM'),
        'https://chatgpt.com',
      );
      expect(
        normalizeCanonicalOrigin('https://chatgpt.com:443'),
        'https://chatgpt.com',
      );
      expect(
        normalizeCanonicalOrigin('https://auth.openai.com:8443/u/login'),
        'https://auth.openai.com:8443',
      );
      expect(normalizeCanonicalOrigin('http://chatgpt.com'), isNull);
      expect(normalizeCanonicalOrigin('file:///etc/passwd'), isNull);
      expect(normalizeCanonicalOrigin('about:blank'), isNull);
      expect(normalizeCanonicalOrigin('https://user@chatgpt.com'), isNull);
      expect(normalizeCanonicalOrigin(''), isNull);
    });
  });

  group('redaction', () {
    test('CredentialSecret.toString masks password completely', () {
      const secretPw = 'MyUltraSecretP@ssw0rd!';
      final meta = SavedCredentialMeta(
        id: 'cred-1',
        origin: 'https://auth.openai.com',
        username: 'alice@example.com',
        accountId: 'acc-1',
        updatedAt: DateTime.utc(2026, 12, 17),
      );
      final secret = CredentialSecret(meta: meta, password: secretPw);

      expect(secret.toString(), isNot(contains(secretPw)));
      expect(secret.toString(), contains('password: ***'));
      expect(meta.toString(), isNot(contains(secretPw)));
    });
  });

  void runVaultContractTests(
    String suiteName,
    CredentialVault Function(_FakeClock clock) makeVault,
  ) {
    group(suiteName, () {
      late _FakeClock clock;
      late CredentialVault vault;

      setUp(() {
        clock = _FakeClock(DateTime.utc(2026, 12, 17, 10, 0));
        vault = makeVault(clock);
      });

      test('saveOrUpdate upserts uniquely by (origin, username)', () async {
        final first = await vault.saveOrUpdate(
          origin: 'https://Auth.OpenAI.com:443',
          username: 'Alice@example.com',
          password: 'pw1',
          accountId: 'acc-1',
        );
        expect(first.origin, 'https://auth.openai.com');
        expect(first.username, 'Alice@example.com');
        expect(first.accountId, 'acc-1');

        clock.current = DateTime.utc(2026, 12, 17, 11, 0);
        final updated = await vault.saveOrUpdate(
          origin: 'https://auth.openai.com',
          username: 'alice@example.com',
          password: 'pw2',
        );
        expect(updated.id, first.id);
        expect(updated.accountId, 'acc-1');
        expect(updated.updatedAt, DateTime.utc(2026, 12, 17, 11, 0));

        final all = await vault.listAll();
        expect(all, hasLength(1));

        final read = await vault.readById(
          first.id,
          expectedOrigin: 'https://auth.openai.com',
        );
        expect(read?.password, 'pw2');
      });

      test('rejects non-HTTPS origin or blank username/password', () async {
        await expectLater(
          vault.saveOrUpdate(
            origin: 'http://chatgpt.com',
            username: 'alice',
            password: 'pw',
          ),
          throwsArgumentError,
        );
        await expectLater(
          vault.saveOrUpdate(
            origin: 'https://chatgpt.com',
            username: '   ',
            password: 'pw',
          ),
          throwsArgumentError,
        );
        await expectLater(
          vault.saveOrUpdate(
            origin: 'https://chatgpt.com',
            username: 'alice',
            password: '',
          ),
          throwsArgumentError,
        );
      });

      test('readForAutoFill prefers accountId, falls back to sole entry, avoids guessing when multiple', () async {
        await vault.saveOrUpdate(
          origin: 'https://chatgpt.com',
          username: 'solo@example.com',
          password: 'pw1',
          accountId: 'acc-a',
        );

        // Exact account match.
        final forA = await vault.readForAutoFill(
          origin: 'https://chatgpt.com',
          accountId: 'acc-a',
        );
        expect(forA?.meta.username, 'solo@example.com');

        // No match for acc-b, but only one credential exists for this origin -> returns sole entry.
        final soleFallback = await vault.readForAutoFill(
          origin: 'https://chatgpt.com',
          accountId: 'acc-b',
        );
        expect(soleFallback?.meta.username, 'solo@example.com');

        // Add second credential on same origin.
        clock.current = DateTime.utc(2026, 12, 17, 12, 0);
        await vault.saveOrUpdate(
          origin: 'https://chatgpt.com',
          username: 'work@example.com',
          password: 'pw2',
          accountId: 'acc-b',
        );

        // Exact account match works for both.
        expect(
          (await vault.readForAutoFill(
            origin: 'https://chatgpt.com',
            accountId: 'acc-a',
          ))?.meta.username,
          'solo@example.com',
        );
        expect(
          (await vault.readForAutoFill(
            origin: 'https://chatgpt.com',
            accountId: 'acc-b',
          ))?.meta.username,
          'work@example.com',
        );

        // Unmatched account with multiple same-origin credentials -> returns null (no blind guess).
        expect(
          await vault.readForAutoFill(
            origin: 'https://chatgpt.com',
            accountId: 'acc-c',
          ),
          isNull,
        );
        expect(
          await vault.readForAutoFill(origin: 'https://chatgpt.com'),
          isNull,
        );

        // listForOrigin orders preferredAccountId first.
        final ordered = await vault.listForOrigin(
          'https://chatgpt.com',
          preferredAccountId: 'acc-a',
        );
        expect(ordered.map((e) => e.username), [
          'solo@example.com',
          'work@example.com',
        ]);
      });

      test('readById strictly enforces expectedOrigin', () async {
        final saved = await vault.saveOrUpdate(
          origin: 'https://auth.openai.com',
          username: 'alice@example.com',
          password: 'pw1',
        );

        expect(
          await vault.readById(
            saved.id,
            expectedOrigin: 'https://evil.example.com',
          ),
          isNull,
        );
        expect(
          await vault.readById(
            saved.id,
            expectedOrigin: 'https://auth.openai.com:8443',
          ),
          isNull,
        );
        expect(
          await vault.readById(
            saved.id,
            expectedOrigin: 'http://auth.openai.com',
          ),
          isNull,
        );
        expect(
          (await vault.readById(
            saved.id,
            expectedOrigin: 'https://AUTH.OPENAI.COM:443',
          ))?.password,
          'pw1',
        );
      });

      test(
        'watchAll emits initial and live updates across delete/deleteAll',
        () async {
          final emissions = <List<SavedCredentialMeta>>[];
          final sub = vault.watchAll().listen(emissions.add);
          await Future<void>.delayed(Duration.zero);
          expect(emissions.last, isEmpty);

          final first = await vault.saveOrUpdate(
            origin: 'https://chatgpt.com',
            username: 'a@example.com',
            password: 'pw1',
          );
          await Future<void>.delayed(Duration.zero);
          expect(emissions.last, hasLength(1));

          await vault.saveOrUpdate(
            origin: 'https://claude.ai',
            username: 'b@example.com',
            password: 'pw2',
          );
          await Future<void>.delayed(Duration.zero);
          expect(emissions.last, hasLength(2));

          await vault.delete(first.id);
          await Future<void>.delayed(Duration.zero);
          expect(emissions.last, hasLength(1));

          await vault.deleteAll();
          await Future<void>.delayed(Duration.zero);
          expect(emissions.last, isEmpty);

          await sub.cancel();
        },
      );
    });
  }

  runVaultContractTests(
    'InMemoryCredentialVault',
    (clock) => InMemoryCredentialVault(clock: clock),
  );

  runVaultContractTests(
    'KeychainCredentialVault',
    (clock) =>
        KeychainCredentialVault(clock: clock, backend: _FakeKeychainBackend()),
  );

  group('KeychainCredentialVault unavailability (zero plaintext fallback)', () {
    test('returns isAvailable false and refuses save on -34018', () async {
      final backend = _FakeKeychainBackend()
        ..failWith = PlatformException(
          code: 'keychainUnavailable',
          message: 'OSStatus -34018',
        );
      final vault = KeychainCredentialVault(
        clock: _FakeClock(DateTime.utc(2026, 12, 17)),
        backend: backend,
      );

      expect(await vault.isAvailable(), isFalse);
      expect(await vault.listAll(), isEmpty);
      expect(
        await vault.readForAutoFill(origin: 'https://chatgpt.com'),
        isNull,
      );
      await expectLater(
        vault.saveOrUpdate(
          origin: 'https://chatgpt.com',
          username: 'alice@example.com',
          password: 'secret',
        ),
        throwsA(isA<CredentialVaultUnavailableException>()),
      );
      expect(backend.items, isEmpty);
    });

    test(
      'rejects tampered secret payload whose origin differs from index',
      () async {
        final backend = _FakeKeychainBackend();
        final vault = KeychainCredentialVault(
          clock: _FakeClock(DateTime.utc(2026, 12, 17)),
          backend: backend,
        );
        final saved = await vault.saveOrUpdate(
          origin: 'https://auth.openai.com',
          username: 'alice@example.com',
          password: 'pw1',
        );
        backend.items['secret.v1.${saved.id}'] = '{"origin":"https://other.example","username":"alice@example.com","password":"pw1"}';

        expect(
          await vault.readById(
            saved.id,
            expectedOrigin: 'https://auth.openai.com',
          ),
          isNull,
        );
      },
    );
  });
}
