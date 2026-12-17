import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/remote/local_only_sync_service.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_sync_service.dart';
import 'package:subtrack/data/repositories/sync_auth_exception.dart';
import 'package:subtrack/data/repositories/sync_state.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';

void main() {
  group('SyncState getters', () {
    final syncedAt = DateTime(2026, 12, 17, 9, 30);

    test('notConfigured and signedOut return null email and lastSyncedAt', () {
      const states = [SyncState.notConfigured(), SyncState.signedOut()];
      for (final s in states) {
        expect(s.email, isNull);
        expect(s.lastSyncedAt, isNull);
      }
    });

    test('signed-in variants expose email and lastSyncedAt', () {
      final states = [
        SyncState.idle(email: 'a@b.com', lastSyncedAt: syncedAt),
        SyncState.syncing(email: 'a@b.com', lastSyncedAt: syncedAt),
        SyncState.offline(email: 'a@b.com', lastSyncedAt: syncedAt),
        SyncState.error(
          email: 'a@b.com',
          message: 'timeout',
          lastSyncedAt: syncedAt,
        ),
        SyncState.cloudUnavailable(email: 'a@b.com', lastSyncedAt: syncedAt),
      ];
      for (final s in states) {
        expect(s.email, 'a@b.com');
        expect(s.lastSyncedAt, syncedAt);
      }
    });
  });

  group('SyncAuthException', () {
    test('equality, hashCode and safe toString', () {
      const a = SyncAuthException(
        SyncAuthErrorKind.rateLimited,
        retryAfter: Duration(seconds: 45),
      );
      const b = SyncAuthException(
        SyncAuthErrorKind.rateLimited,
        retryAfter: Duration(seconds: 45),
      );
      const c = SyncAuthException(SyncAuthErrorKind.network);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains('rateLimited'));
      expect(c.toString(), 'SyncAuthException(network)');
    });
  });

  group('LocalOnlySyncService', () {
    const service = LocalOnlySyncService();

    test('emits notConfigured and rejects OTP calls', () async {
      expect(await service.watchState().first, const SyncState.notConfigured());
      await expectLater(
        service.sendOtp('user@example.com'),
        throwsA(const SyncAuthException(SyncAuthErrorKind.notConfigured)),
      );
      await expectLater(
        service.verifyOtp('user@example.com', '123456'),
        throwsA(const SyncAuthException(SyncAuthErrorKind.notConfigured)),
      );
      await service.syncNow();
      await service.signOut();
    });
  });

  group('InMemorySyncService', () {
    final now = DateTime(2026, 12, 17, 10);

    test('validates email and OTP, signs in, syncs, and signs out', () async {
      final service = InMemorySyncService(
        clock: FixedClock(now),
        latency: Duration.zero,
        expectedCode: '654321',
      );
      addTearDown(service.dispose);

      expect(await service.watchState().first, const SyncState.signedOut());

      await expectLater(
        service.sendOtp('bad-email'),
        throwsA(const SyncAuthException(SyncAuthErrorKind.invalidEmail)),
      );

      await service.sendOtp(' User@Example.com ');

      await expectLater(
        service.verifyOtp('user@example.com', '000000'),
        throwsA(const SyncAuthException(SyncAuthErrorKind.invalidOrExpiredOtp)),
      );

      await service.verifyOtp(' User@Example.com ', '654 321');
      expect(
        service.currentState,
        SyncState.idle(email: 'user@example.com', lastSyncedAt: now),
      );

      service.syncOutcome = FakeSyncOutcome.offline;
      await service.syncNow();
      expect(
        service.currentState,
        SyncState.offline(email: 'user@example.com', lastSyncedAt: now),
      );

      service
        ..syncOutcome = FakeSyncOutcome.error
        ..syncErrorMessage = '服务响应超时';
      await service.syncNow();
      expect(
        service.currentState,
        SyncState.error(
          email: 'user@example.com',
          message: '服务响应超时',
          lastSyncedAt: now,
        ),
      );

      service.syncOutcome = FakeSyncOutcome.cloudUnavailable;
      await service.syncNow();
      expect(
        service.currentState,
        SyncState.cloudUnavailable(
          email: 'user@example.com',
          lastSyncedAt: now,
        ),
      );

      service.syncOutcome = FakeSyncOutcome.ok;
      await service.syncNow();
      expect(
        service.currentState,
        SyncState.idle(email: 'user@example.com', lastSyncedAt: now),
      );

      await service.signOut();
      expect(service.currentState, const SyncState.signedOut());
    });
  });

  group('DI syncServiceProvider switch', () {
    test('uses LocalOnlySyncService when SUBTRACK_FAKE_DATA is false', () {
      final container = ProviderContainer(
        overrides: [useFakeDataProvider.overrideWithValue(false)],
      );
      addTearDown(container.dispose);
      expect(container.read(syncServiceProvider), isA<LocalOnlySyncService>());
    });

    test('uses InMemorySyncService when SUBTRACK_FAKE_DATA is true', () {
      final container = ProviderContainer(
        overrides: [useFakeDataProvider.overrideWithValue(true)],
      );
      addTearDown(container.dispose);
      expect(container.read(syncServiceProvider), isA<InMemorySyncService>());
    });
  });
}
