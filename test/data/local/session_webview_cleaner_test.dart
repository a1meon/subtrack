import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:session_webview/session_webview.dart';
import 'package:subtrack/data/local/drift_account_repository.dart';
import 'package:subtrack/data/local/session_webview_cleaner.dart';

import 'local_test_env.dart';

class _FakeSessionWebViewClient extends SessionWebViewClient {
  _FakeSessionWebViewClient(this._onClear);

  final Future<void> Function(String sessionKey, int attempt) _onClear;
  int attempts = 0;

  @override
  Future<void> clear(String sessionKey) {
    attempts++;
    return _onClear(sessionKey, attempts);
  }
}

void main() {
  group('SessionWebViewCleaner', () {
    test(
      'retries transient sessionInUse until native WebView releases lock',
      () async {
        final client = _FakeSessionWebViewClient((key, attempt) async {
          if (attempt <= 2) {
            throw PlatformException(
              code: 'sessionInUse',
              message: 'close the web view before clearing its session',
            );
          }
        });
        final cleaner = SessionWebViewCleaner(client, const [
          Duration.zero,
          Duration.zero,
          Duration.zero,
        ]);

        await cleaner.clear('session-1');
        expect(client.attempts, 3);
      },
    );

    test('rethrows non-sessionInUse PlatformException immediately', () async {
      final client = _FakeSessionWebViewClient((key, attempt) async {
        throw PlatformException(code: 'clearFailed', message: 'disk error');
      });
      final cleaner = SessionWebViewCleaner(client, const [
        Duration.zero,
        Duration.zero,
      ]);

      await expectLater(
        cleaner.clear('session-2'),
        throwsA(
          isA<PlatformException>().having((e) => e.code, 'code', 'clearFailed'),
        ),
      );
      expect(client.attempts, 1);
    });

    test(
      'gives up cleanly after exhausting retries on persistent sessionInUse',
      () async {
        final client = _FakeSessionWebViewClient((key, attempt) async {
          throw PlatformException(code: 'sessionInUse', message: 'still open');
        });
        final cleaner = SessionWebViewCleaner(client, const [
          Duration.zero,
          Duration.zero,
        ]);

        await expectLater(
          cleaner.clear('session-3'),
          throwsA(
            isA<PlatformException>().having(
              (e) => e.code,
              'code',
              'sessionInUse',
            ),
          ),
        );
        expect(client.attempts, 3);
      },
    );

    test('DriftAccountRepository.delete commits soft-delete even when SessionWebViewCleaner hits sessionInUse', () async {
      final env = LocalTestEnv();
      addTearDown(env.dispose);
      await env.platforms.watchAll().first;
      final client = _FakeSessionWebViewClient((key, attempt) async {
        throw PlatformException(code: 'sessionInUse', message: 'still open');
      });
      final cleaner = SessionWebViewCleaner(client, const [Duration.zero]);
      final repo = DriftAccountRepository(
        db: env.db,
        sessionCleaner: cleaner,
        clock: env.clock,
      );

      final acc = await repo.create(platformId: 'chatgpt', label: '临时号');
      await repo.delete(acc.id);

      // Account row is soft-deleted regardless of sessionInUse failure.
      expect(await repo.find(acc.id), isNull);
      expect(await repo.watchByPlatform('chatgpt').first, isEmpty);
      expect(client.attempts, 2);
    });
  });
}
