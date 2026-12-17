import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/remote/supabase_sync_gateway.dart';
import 'package:subtrack/data/remote/sync_remote_gateway.dart';
import 'package:subtrack/data/repositories/sync_auth_exception.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('buildKeysetCursorFilter', () {
    test(
      'builds Z-terminated UTC PostgREST OR filter when lastId is present',
      () {
        final cursor = SyncCursor(
          updatedAt: DateTime.utc(2026, 12, 17, 10, 20, 30, 123, 456),
          lastId: 'acc-001',
        );
        final filter = buildKeysetCursorFilter(cursor);
        expect(
          filter,
          'updated_at.gt.2026-12-17T10:20:30.123456Z,'
          'and(updated_at.eq.2026-12-17T10:20:30.123456Z,id.gt.acc-001)',
        );
        expect(filter, isNot(contains('+')));
      },
    );

    test('returns null for legacy cursor without lastId', () {
      final legacy = SyncCursor(updatedAt: DateTime.utc(2026, 12, 17, 10));
      expect(buildKeysetCursorFilter(legacy), isNull);
    });
  });

  group('classifySyncError (syncNow)', () {
    test('classifies transport and timeout errors as offline', () {
      expect(
        classifySyncError(const SocketException('offline')).kind,
        SyncFailureKind.offline,
      );
      expect(
        classifySyncError(TimeoutException('timed out')).kind,
        SyncFailureKind.offline,
      );
      expect(
        classifySyncError(
          AuthRetryableFetchException(message: 'connection reset'),
        ).kind,
        SyncFailureKind.offline,
      );
    });

    test('classifies 5xx/paused statuses as cloudUnavailable', () {
      expect(
        classifySyncError(
          AuthRetryableFetchException(
            message: 'service unavailable',
            statusCode: '503',
          ),
        ).kind,
        SyncFailureKind.cloudUnavailable,
      );
      expect(
        classifySyncError(
          const AuthException('service unavailable', statusCode: '503'),
        ).kind,
        SyncFailureKind.cloudUnavailable,
      );
      expect(
        classifySyncError(
          const PostgrestException(message: 'paused', code: '540'),
        ).kind,
        SyncFailureKind.cloudUnavailable,
      );
      expect(
        classifySyncError(
          const PostgrestException(message: 'db down', code: 'PGRST000'),
        ).kind,
        SyncFailureKind.cloudUnavailable,
      );
    });

    test(
      'classifies 401, PGRST301/302/303, and JWT expired errors as authExpired',
      () {
        expect(
          classifySyncError(
            const AuthException('unauthorized', statusCode: '401'),
          ).kind,
          SyncFailureKind.authExpired,
        );
        expect(
          classifySyncError(
            const AuthException('expired', code: 'refresh_token_not_found'),
          ).kind,
          SyncFailureKind.authExpired,
        );
        for (final code in ['PGRST301', 'PGRST302', 'PGRST303']) {
          expect(
            classifySyncError(
              PostgrestException(message: 'auth error', code: code),
            ).kind,
            SyncFailureKind.authExpired,
            reason: 'expected $code -> authExpired',
          );
        }
        expect(
          classifySyncError(
            const PostgrestException(message: 'JWT expired', code: '400'),
          ).kind,
          SyncFailureKind.authExpired,
        );
      },
    );

    test('redacts logMessage and returns friendly Chinese userMessage without raw SQL', () {
      const fakeKey =
          'sb_'
          'publishable_secretKey123';
      final classified = classifySyncError(
        const PostgrestException(
          message:
              'duplicate key value violates unique constraint '
              '"accounts_label_unique" for alice@example.com Bearer tok123 $fakeKey',
          code: '23505',
        ),
      );
      expect(classified.kind, SyncFailureKind.error);
      expect(classified.logMessage, isNot(contains('alice@example.com')));
      expect(classified.logMessage, isNot(contains('tok123')));
      expect(classified.logMessage, isNot(contains(fakeKey)));
      expect(classified.logMessage, contains('<email>'));
      expect(classified.logMessage, contains('***'));

      // User-facing message is friendly Chinese with zero raw English SQL.
      expect(classified.userMessage, '同步失败，请稍后重试');
      expect(classified.userMessage, isNot(contains('accounts_label_unique')));
      expect(classified.userMessage, isNot(contains('23505')));
    });
  });

  group('mapSyncAuthError (sendOtp / verifyOtp)', () {
    test('maps invalid email errors', () {
      expect(
        mapSyncAuthError(
          const AuthException(
            'Unable to validate email address: invalid format',
            statusCode: '400',
            code: 'email_address_invalid',
          ),
        ),
        const SyncAuthException(SyncAuthErrorKind.invalidEmail),
      );
    });

    test('maps invalid or expired OTP errors', () {
      expect(
        mapSyncAuthError(
          const AuthException(
            'Token has expired or is invalid',
            statusCode: '403',
            code: 'otp_expired',
          ),
        ),
        const SyncAuthException(SyncAuthErrorKind.invalidOrExpiredOtp),
      );
    });

    test('maps rate limit errors and extracts retryAfter duration', () {
      expect(
        mapSyncAuthError(
          const AuthException(
            'For security purposes, you can only request this after 45 seconds.',
            statusCode: '429',
            code: 'over_email_send_rate_limit',
          ),
        ),
        const SyncAuthException(
          SyncAuthErrorKind.rateLimited,
          retryAfter: Duration(seconds: 45),
        ),
      );
    });

    test('maps network errors vs cloudUnavailable', () {
      expect(
        mapSyncAuthError(const SocketException('no route')),
        const SyncAuthException(SyncAuthErrorKind.network),
      );
      expect(
        mapSyncAuthError(
          AuthRetryableFetchException(message: 'connection closed'),
        ),
        const SyncAuthException(SyncAuthErrorKind.network),
      );
      expect(
        mapSyncAuthError(
          const AuthException('project paused', statusCode: '503'),
        ),
        const SyncAuthException(SyncAuthErrorKind.cloudUnavailable),
      );
      expect(
        mapSyncAuthError(
          AuthRetryableFetchException(message: 'paused', statusCode: '540'),
        ),
        const SyncAuthException(SyncAuthErrorKind.cloudUnavailable),
      );
    });

    test('passes through SyncAuthException including notConfigured', () {
      const original = SyncAuthException(SyncAuthErrorKind.notConfigured);
      expect(mapSyncAuthError(original), same(original));
    });

    test('maps unrecognized errors to unknown without exposing raw text', () {
      final ex = mapSyncAuthError(
        const AuthException(
          'unexpected failure for bob@example.com token=secret123',
          statusCode: '400',
        ),
      );
      expect(ex, const SyncAuthException(SyncAuthErrorKind.unknown));
      expect('$ex', isNot(contains('bob@example.com')));
      expect('$ex', isNot(contains('secret123')));
    });
  });
}
