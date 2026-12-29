import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/remote/dto/account_dto.dart';
import 'package:subtrack/data/remote/sync_remote_gateway.dart';
import 'package:subtrack/data/repositories/sync_state.dart';
import 'package:subtrack/data/sync/sync_engine.dart';

import '../local/local_test_env.dart';
import 'fake_sync_remote.dart';

class _Remote extends FakeSyncRemote {
  String fault = '';
  Future<void> Function()? onPush;
  final pullStarted = Completer<void>();
  final releasePull = Completer<void>();
  @override
  Future<List<AccountDto>> upsertAccounts(List<AccountDto> items) async {
    await onPush?.call();
    switch (fault) {
      case 'missing':
        return [];
      case 'duplicate':
        final row = items.first.copyWith(
          serverUpdatedAt: nextServerTimestamp(),
        );
        return [row, row];
      case 'wrong':
        return [
          AccountDto(
            id: items.single.id,
            userId: 'other',
            platformId: 'claude',
            label: 'hidden',
            serverUpdatedAt: nextServerTimestamp(),
          ),
        ];
    }
    return super.upsertAccounts(items);
  }

  @override
  Future<List<AccountDto>> fetchAccounts({
    required String userId,
    SyncCursor? after,
    int limit = 500,
  }) async {
    if (fault == 'hold') {
      pullStarted.complete();
      await releasePull.future;
      return [
        AccountDto(
          id: 'previous-session',
          userId: userId,
          platformId: 'claude',
          label: 'Stale',
          serverUpdatedAt: nextServerTimestamp(),
        ),
      ];
    }
    if (fault == 'foreign') {
      return [
        AccountDto(
          id: 'other-account',
          userId: 'other',
          platformId: 'claude',
          label: 'hidden',
          serverUpdatedAt: nextServerTimestamp(),
        ),
      ];
    }
    return super.fetchAccounts(userId: userId, after: after, limit: limit);
  }
}

void main() {
  late _Remote remote;
  late LocalTestEnv env;
  late SyncEngine engine;
  setUp(() async {
    env = LocalTestEnv();
    remote = _Remote()..setSignedInUser('user-1');
    engine = SyncEngine(
      db: env.db,
      auth: remote,
      remote: remote,
      clock: env.clock,
      sessionCleaner: env.cleaner,
      retryDelays: const [],
    );
    await engine.start();
  });
  tearDown(() async {
    await engine.dispose();
    await remote.dispose();
    await env.dispose();
  });
  test(
    'a delayed response cannot cross sign-out and sign-in with the same id',
    () async {
      remote.fault = 'hold';
      final first = engine.syncNow();
      await remote.pullStarted.future;
      await engine.signOut();
      remote.fault = '';
      remote.setSignedInUser('user-1');
      final next = engine.syncNow();
      remote.releasePull.complete();
      await Future.wait([first, next]);
      expect(engine.currentState, isA<SyncIdle>());
      expect(await env.accounts.find('previous-session'), isNull);
    },
  );
  for (final reason in ['missing', 'duplicate', 'wrong', 'foreign']) {
    test(
      'reject $reason response, preserve queue and last good timestamp, retry without duplicates',
      () async {
        final last = engine.currentState.lastSyncedAt;
        expect(last, isNotNull);
        final a = await env.accounts.create(
          platformId: 'claude',
          label: 'Local',
        );
        expect(await engine.watchPendingCount().first, 1);
        env.clock.current = env.clock.now().add(const Duration(minutes: 1));
        remote.fault = reason;
        await engine.syncNow();
        expect(engine.currentState, isA<SyncError>());
        expect(engine.currentState.lastSyncedAt, last);
        expect(await env.accounts.find('other-account'), isNull);
        expect(await engine.watchPendingCount().first, 1);
        remote.fault = '';
        await engine.syncNow();
        expect(await engine.watchPendingCount().first, 0);
        expect(remote.accounts.keys, [a.id]);
        expect(engine.currentState, isA<SyncIdle>());
      },
    );
  }
  test('an edit in the same clock tick as the upload stays pending', () async {
    final a = await env.accounts.create(platformId: 'claude', label: 'One');
    remote.onPush = () async {
      remote.onPush = null;
      await env.accounts.update(a.copyWith(label: 'Two'));
    };
    await engine.syncNow();
    expect(remote.accounts[a.id]!.label, 'One');
    expect(await engine.watchPendingCount().first, 1);
    await engine.syncNow();
    expect(remote.accounts[a.id]!.label, 'Two');
    expect(await engine.watchPendingCount().first, 0);
  });
  test(
    'failed sign-out cannot silently restore a cached remote session',
    () async {
      remote.signOutError = const SocketException('offline');
      await engine.signOut();
      await env.accounts.create(platformId: 'claude', label: 'Only local');
      await engine.onResumed();
      await engine.syncNow();
      expect(engine.currentState, isA<SyncSignedOut>());
      expect(remote.accounts, isEmpty);
      expect(await engine.watchPendingCount().first, 1);
    },
  );
  test('watcher receives sign-out even during the first emission', () async {
    final first = engine.watchState().take(2).toList();
    await engine.signOut();
    final events = await first.timeout(const Duration(seconds: 2));
    expect(events.first, isA<SyncIdle>());
    expect(events.last, isA<SyncSignedOut>());
  });
}
