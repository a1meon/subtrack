import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/env.dart';
import 'package:subtrack/data/remote/supabase_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('AppEnv', () {
    test('defaults to local-only when dart-defines are not passed', () {
      expect(AppEnv.supabaseUrl, isEmpty);
      expect(AppEnv.supabasePublishableKey, isEmpty);
      expect(AppEnv.hasSupabase, isFalse);
    });
  });

  group('SupabaseConfig', () {
    test('example values and whitespace do not enable sync', () {
      for (final config in const [
        SupabaseConfig(
          url: 'https://YOUR_PROJECT_REF.supabase.co',
          publishableKey: 'fixture',
        ),
        SupabaseConfig(
          url: 'https://test.invalid',
          publishableKey: 'sb_publishable_REPLACE_ME',
        ),
        SupabaseConfig(url: 'https://test.invalid', publishableKey: '  '),
      ]) {
        expect(config.isConfigured, isFalse);
      }
    });

    test('isConfigured requires valid http(s) url and non-empty key', () {
      expect(
        const SupabaseConfig(url: '', publishableKey: 'k').isConfigured,
        isFalse,
      );
      expect(
        const SupabaseConfig(
          url: 'https://example.supabase.co',
          publishableKey: '',
        ).isConfigured,
        isFalse,
      );
      expect(
        const SupabaseConfig(
          url: 'not-a-url',
          publishableKey: 'k',
        ).isConfigured,
        isFalse,
      );
      expect(
        const SupabaseConfig(
          url: 'https://example.supabase.co',
          publishableKey: 'test-key-value',
        ).isConfigured,
        isTrue,
      );
    });

    test('toString never leaks publishableKey', () {
      const cfg = SupabaseConfig(
        url: 'https://example.supabase.co',
        publishableKey: 'super-secret-value-123',
      );
      expect('$cfg', isNot(contains('super-secret-value-123')));
    });
  });

  group('SupabaseBootstrap', () {
    test(
      'skips initialization and stays local-only when unconfigured',
      () async {
        var called = false;
        final bootstrap = SupabaseBootstrap(
          config: const SupabaseConfig(url: '', publishableKey: ''),
          initializer:
              ({
                required url,
                required publishableKey,
                required sessionStorageKey,
              }) async {
                called = true;
                return SupabaseClient(url, publishableKey);
              },
        );

        expect(await bootstrap.initialize(), isFalse);
        expect(called, isFalse);
        expect(bootstrap.isInitialized, isFalse);
        expect(bootstrap.client, isNull);
      },
    );

    test('passes trimmed url and publishableKey when configured and initializes once', () async {
      final calls = <(String, String, String)>[];
      late SupabaseClient created;
      final bootstrap = SupabaseBootstrap(
        config: const SupabaseConfig(
          url: '  https://example.supabase.co  ',
          publishableKey: '  test-key-123  ',
        ),
        initializer:
            ({
              required url,
              required publishableKey,
              required sessionStorageKey,
            }) async {
              calls.add((url, publishableKey, sessionStorageKey));
              created = SupabaseClient(
                url,
                publishableKey,
                authOptions: const AuthClientOptions(autoRefreshToken: false),
              );
              return created;
            },
      );
      addTearDown(() => created.dispose());

      expect(await bootstrap.initialize(), isTrue);
      expect(await bootstrap.initialize(), isTrue);
      expect(calls, hasLength(1));
      expect(calls.single.$1, 'https://example.supabase.co');
      expect(calls.single.$2, 'test-key-123');
      expect(calls.single.$3, 'subtrack-sb-example-auth-token');
      expect(bootstrap.isInitialized, isTrue);
      expect(bootstrap.client, same(created));
    });

    test(
      'falls back to local-only without throwing if initialization fails',
      () async {
        final bootstrap = SupabaseBootstrap(
          config: const SupabaseConfig(
            url: 'https://example.supabase.co',
            publishableKey: 'test-key-123',
          ),
          initializer:
              ({
                required url,
                required publishableKey,
                required sessionStorageKey,
              }) async {
                throw StateError('storage unavailable');
              },
        );

        expect(await bootstrap.initialize(), isFalse);
        expect(bootstrap.isInitialized, isFalse);
        expect(bootstrap.client, isNull);
      },
    );
  });
}
