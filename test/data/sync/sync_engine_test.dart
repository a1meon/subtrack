import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/remote/dto/account_dto.dart';
import 'package:subtrack/data/remote/dto/custom_platform_dto.dart';
import 'package:subtrack/data/remote/dto/subscription_dto.dart';
import 'package:subtrack/data/remote/sync_remote_gateway.dart';
import 'package:subtrack/data/repositories/sync_auth_exception.dart';
import 'package:subtrack/data/repositories/sync_state.dart';
import 'package:subtrack/data/sync/sync_cursor_store.dart';
import 'package:subtrack/data/sync/sync_dirty.dart';
import 'package:subtrack/data/sync/sync_engine.dart';
import 'package:subtrack/data/sync/sync_metadata_store.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../local/local_test_env.dart';
import 'fake_sync_remote.dart';

void main() {
  late LocalTestEnv env;
  late FakeSyncRemote remote;
  late SyncEngine engine;

  SyncEngine makeEngine({
    Duration writeDebounce = const Duration(milliseconds: 30),
    Duration realtimeDebounce = const Duration(milliseconds: 20),
    List<Duration> retryDelays = const [
      Duration(milliseconds: 25),
      Duration(milliseconds: 50),
    ],
    int pullPageSize = 500,
  }) => SyncEngine(
    db: env.db,
    auth: remote,
    remote: remote,
    clock: env.clock,
    sessionCleaner: env.cleaner,
    writeDebounce: writeDebounce,
    realtimeDebounce: realtimeDebounce,
    retryDelays: retryDelays,
    pullPageSize: pullPageSize,
  );

  setUp(() {
    env = LocalTestEnv(now: DateTime.utc(2026, 12, 17, 10));
    remote = FakeSyncRemote(serverStart: DateTime.utc(2026, 12, 17, 10));
    engine = makeEngine();
  });

  tearDown(() async {
    await engine.dispose();
    await remote.dispose();
    await env.dispose();
  });

  SubscriptionDraft makeDraft(
    String accountId, {
    String? id,
    String planName = 'Plus',
    int priceMinor = 2000,
    String currency = 'USD',
    List<int>? reminderOffsets,
  }) => SubscriptionDraft(
    id: id,
    accountId: accountId,
    planName: planName,
    priceMinor: priceMinor,
    currency: currency,
    cycle: BillingCycle.monthly,
    anchorDate: LocalDate(2026, 12, 1),
    nextDueDate: LocalDate(2027, 1, 1),
    reminderOffsets: reminderOffsets,
  );

  SubscriptionDto makeRemoteSub({
    required String id,
    required String accountId,
    String userId = 'user-1',
    String planName = 'Team',
    DateTime? deletedAt,
  }) => SubscriptionDto(
    id: id,
    userId: userId,
    accountId: accountId,
    planName: planName,
    priceMinor: 3000,
    currency: 'USD',
    cycleUnit: CycleUnit.month,
    cycleCount: 1,
    anchorDate: LocalDate(2026, 12, 1),
    nextDueDate: LocalDate(2027, 1, 1),
    autoRenew: true,
    status: SubscriptionStatus.active,
    source: DataSource.manual,
    manualFields: const {},
    reminderOffsets: null,
    deletedAt: deletedAt,
  );

  group('local-only fallback mode & SyncState getters', () {
    test('emits notConfigured and rejects OTP with SyncAuthErrorKind.notConfigured', () async {
      final localOnly = SyncEngine.localOnly();
      addTearDown(localOnly.dispose);

      expect(localOnly.isConfigured, isFalse);
      final state = await localOnly.watchState().first;
      expect(state, const SyncState.notConfigured());
      expect(state.email, isNull);
      expect(state.lastSyncedAt, isNull);

      await localOnly.start();
      await localOnly.onResumed();
      await localOnly.syncNow();
      await localOnly.signOut();
      expect(localOnly.currentState, const SyncState.notConfigured());

      await expectLater(
        localOnly.sendOtp('user@example.com'),
        throwsA(const SyncAuthException(SyncAuthErrorKind.notConfigured)),
      );
      await expectLater(
        localOnly.verifyOtp('user@example.com', '123456'),
        throwsA(const SyncAuthException(SyncAuthErrorKind.notConfigured)),
      );
    });

    test('SyncState convenience getters expose email and lastSyncedAt', () {
      final t = DateTime.utc(2026, 12, 17, 10, 30);
      expect(const SyncState.signedOut().email, isNull);
      expect(const SyncState.signedOut().lastSyncedAt, isNull);
      expect(const SyncState.notConfigured().email, isNull);

      final idle = SyncState.idle(email: 'a@b.com', lastSyncedAt: t);
      expect(idle.email, 'a@b.com');
      expect(idle.lastSyncedAt, t);

      final offline = SyncState.offline(email: 'a@b.com', lastSyncedAt: t);
      expect(offline.email, 'a@b.com');
      expect(offline.lastSyncedAt, t);

      final err = SyncState.error(
        email: 'a@b.com',
        message: '同步失败，请稍后重试',
        lastSyncedAt: t,
      );
      expect(err.email, 'a@b.com');
      expect(err.lastSyncedAt, t);
    });
  });

  group('dirty detection & push localUpdatedAt preservation', () {
    test('detects dirty solely from dirty flag or null serverUpdatedAt', () {
      final t = DateTime.utc(2026, 12, 17, 10);
      expect(isRowDirty(dirty: true, serverUpdatedAt: t), isTrue);
      expect(isRowDirty(dirty: false, serverUpdatedAt: null), isTrue);
      expect(isRowDirty(dirty: false, serverUpdatedAt: t), isFalse);
    });

    test('push clears dirty without overwriting on-device localUpdatedAt and does not loop on clock skew', () async {
      // Device clock is 10 minutes ahead of server clock.
      final localWriteTime = DateTime.utc(2026, 12, 17, 10, 10);
      env.clock.current = localWriteTime;
      final acc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'skew',
      );
      final sub = await env.subscriptions.upsert(makeDraft(acc.id));

      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      final row = await (env.db.select(
        env.db.subscriptions,
      )..where((t) => t.id.equals(sub.id))).getSingle();
      expect(row.dirty, isFalse);
      expect(row.localUpdatedAt, localWriteTime);
      expect(row.serverUpdatedAt, isNot(localWriteTime));

      // Subsequent sync must NOT re-push the clean row.
      remote.pushOrder.clear();
      await engine.syncNow();
      expect(remote.pushOrder, isEmpty);
    });
  });

  group('OTP auth normalization, user_id backfill, signOut, and cross-account guard', () {
    test('normalizes email (trim/lowercase) and OTP (spaces/dashes) and maps auth errors', () async {
      await engine.start();
      await expectLater(
        engine.sendOtp('bad-email'),
        throwsA(const SyncAuthException(SyncAuthErrorKind.invalidEmail)),
      );
      await expectLater(
        engine.verifyOtp('user@example.com', '12345'),
        throwsA(const SyncAuthException(SyncAuthErrorKind.invalidOrExpiredOtp)),
      );

      remote.authError = const AuthException(
        'Request again after 60 seconds',
        statusCode: '429',
        code: 'over_email_send_rate_limit',
      );
      await expectLater(
        engine.sendOtp('User@Example.COM'),
        throwsA(
          const SyncAuthException(
            SyncAuthErrorKind.rateLimited,
            retryAfter: Duration(seconds: 60),
          ),
        ),
      );

      remote.authError = null;
      await engine.sendOtp('  User@Example.COM  ');
      expect(remote.sentOtpEmails, ['user@example.com']);

      await engine.verifyOtp('  User@Example.COM  ', ' 123 - 456 ');
      expect(remote.verifiedOtps, [('user@example.com', '123456')]);
      expect(engine.currentState.email, 'user@example.com');
    });

    test('verifyOtp backfills null user_id rows across all 3 tables, sets email/lastSyncedAt, and pushes in FK order', () async {
      final custom = await env.platforms.addCustom(name: 'Linear');
      final acc = await env.accounts.create(
        platformId: custom.id,
        label: 'team',
      );
      final sub = await env.subscriptions.upsert(
        makeDraft(acc.id, reminderOffsets: const [3, 1, 0]),
      );

      expect((await env.accounts.find(acc.id))!.userId, isNull);
      expect(sub.userId, isNull);

      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      expect(engine.currentState, isA<SyncIdle>());
      expect(engine.currentState.email, 'user@example.com');
      expect(engine.currentState.lastSyncedAt, env.clock.now().toUtc());
      expect(remote.pushOrder, [
        'custom_platforms',
        'accounts:active',
        'subscriptions',
      ]);
      expect(remote.customPlatforms[custom.id]!.userId, 'user-1');
      expect(remote.accounts[acc.id]!.userId, 'user-1');
      expect(remote.subscriptions[sub.id]!.userId, 'user-1');
      expect(remote.subscriptions[sub.id]!.reminderOffsets, [3, 1, 0]);

      final owner = await SyncMetadataStore(env.db).readLocalOwner();
      expect(
        owner,
        const SyncLocalOwner(userId: 'user-1', email: 'user@example.com'),
      );

      for (final payload in remote.pushedPayloads) {
        expect(payload.containsKey('session_key'), isFalse);
        expect(payload.containsKey('last_read_at'), isFalse);
        expect(payload.containsKey('read_status'), isFalse);
        expect(payload.containsKey('local_icon_path'), isFalse);
        expect(payload.containsKey('local_updated_at'), isFalse);
        expect(payload.containsKey('dirty'), isFalse);
      }
    });

    test('signOut completes locally even on network failure, preserves data/dirty edits, and resumes for same account', () async {
      final acc = await env.accounts.create(platformId: 'chatgpt', label: 'u1');
      final sub = await env.subscriptions.upsert(makeDraft(acc.id));

      await engine.start();
      await engine.verifyOtp('u1@example.com', '123456');
      expect(remote.activeRealtimeSubscriptions, 1);

      remote.signOutError = const SocketException('offline');
      await engine.signOut();
      remote.signOutError = null;

      expect(engine.currentState, const SyncState.signedOut());
      expect(remote.activeRealtimeSubscriptions, 0);
      expect(await env.subscriptions.watchHome().first, hasLength(1));
      expect(env.cleaner.cleared, isEmpty);

      await env.subscriptions.upsert(
        makeDraft(acc.id, id: sub.id, planName: 'Pro Offline Edit'),
      );
      final localNew = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'created-offline',
      );

      await engine.verifyOtp('u1@example.com', '123456');
      expect(engine.currentState, isA<SyncIdle>());
      expect(remote.subscriptions[sub.id]!.planName, 'Pro Offline Edit');
      expect(remote.accounts.containsKey(localNew.id), isTrue);
    });

    test('custom V2 fallback echo keeps the local category and synced subscription choice', () async {
      final platform = await env.platforms.addCustom(
        name: 'Cursor Plus',
        category: PlatformCategory.security,
        iconEmoji: '🔐',
      );
      final account = await env.accounts.create(
        platformId: platform.id,
        label: 'work',
      );
      final sub = await env.subscriptions.upsert(makeDraft(account.id));
      await engine.start();
      await engine.verifyOtp('u1@example.com', '123456');
      final dto = remote.customPlatforms[platform.id]!;
      expect(dto.toRemoteJson()['category'], 'other');
      expect(
        remote.subscriptions[sub.id]!.manualFields,
        contains('category:security'),
      );
      remote.putRemoteCustomPlatform(
        CustomPlatformDto.fromRemoteJson({
          ...dto.toRemoteJson(),
          'name': 'Cursor Plus 2',
          'updated_at': dto.serverUpdatedAt!.toIso8601String(),
        }),
      );
      await engine.syncNow();
      final local = (await env.platforms.watchAll().first).last;
      expect(local.name, 'Cursor Plus 2');
      expect(local.iconEmoji, '🔐');
      expect(local.category, PlatformCategory.security);
      expect(
        (await env.subscriptions.watchHome().first).single.category,
        PlatformCategory.security,
      );
    });

    test('cross-account sign-in intercepts and pauses sync without polluting new account', () async {
      final acc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'alice-account',
      );
      await env.subscriptions.upsert(makeDraft(acc.id));

      await engine.start();
      await engine.verifyOtp('alice@example.com', '123456');
      expect(remote.accounts.containsKey(acc.id), isTrue);

      await engine.signOut();

      remote.putRemoteCustomPlatform(
        const CustomPlatformDto(
          id: 'bob-platform',
          userId: 'user-2',
          name: 'BobOnly',
        ),
      );

      remote.nextVerifiedUserId = 'user-2';
      await engine.verifyOtp('bob@example.com', '123456');

      expect(engine.isAccountMismatchBlocked, isTrue);
      expect(engine.currentState, isA<SyncError>());
      expect(engine.currentState.email, 'bob@example.com');
      expect(remote.activeRealtimeSubscriptions, 0);

      expect(
        remote.accounts.values.where((a) => a.userId == 'user-2'),
        isEmpty,
      );
      expect(
        remote.subscriptions.values.where((s) => s.userId == 'user-2'),
        isEmpty,
      );
      final localPlatforms = await env.db.select(env.db.customPlatforms).get();
      expect(localPlatforms.any((p) => p.id == 'bob-platform'), isFalse);

      await engine.syncNow();
      expect(engine.currentState, isA<SyncError>());
      expect(
        remote.accounts.values.where((a) => a.userId == 'user-2'),
        isEmpty,
      );

      await engine.signOut();
      remote.nextVerifiedUserId = 'user-1';
      await engine.verifyOtp('alice@example.com', '123456');
      expect(engine.isAccountMismatchBlocked, isFalse);
      expect(engine.currentState, isA<SyncIdle>());
    });
  });

  group('[B-1] keyset composite cursor pagination & legacy compatibility', () {
    test('pulls all 5 rows sharing the exact same updated_at across pageSize=2 with zero loss', () async {
      await engine.dispose();
      engine = makeEngine(pullPageSize: 2);
      remote.setSignedInUser('user-1');

      final sharedStamp = DateTime.utc(2026, 12, 17, 12, 0, 0, 123, 456);
      for (var i = 1; i <= 5; i++) {
        remote.putRemoteCustomPlatform(
          CustomPlatformDto(id: 'cp-0$i', userId: 'user-1', name: 'P$i'),
          updatedAt: sharedStamp,
        );
      }

      await engine.start();

      final rows = await env.db.select(env.db.customPlatforms).get();
      expect(rows.map((r) => r.id).toSet(), {
        'cp-01',
        'cp-02',
        'cp-03',
        'cp-04',
        'cp-05',
      });
      final storedCursor = await SyncCursorStore(env.db)
          .read('user-1', SyncTable.customPlatforms);
      expect(storedCursor, SyncCursor(updatedAt: sharedStamp, lastId: 'cp-05'));
    });

    test(
      'reads legacy cursor JSON without last_id and pulls boundary rows safely',
      () async {
        final sharedStamp = DateTime.utc(2026, 12, 17, 12);
        await env.db
            .into(env.db.deviceSettings)
            .insertOnConflictUpdate(
              DeviceSettingsCompanion.insert(
                key: 'sync_cursor:user-1:custom_platforms',
                value: jsonEncode({
                  'updated_at': sharedStamp.toIso8601String(),
                }),
              ),
            );
        remote.putRemoteCustomPlatform(
          const CustomPlatformDto(id: 'cp-a', userId: 'user-1', name: 'A'),
          updatedAt: sharedStamp,
        );
        remote.putRemoteCustomPlatform(
          const CustomPlatformDto(id: 'cp-b', userId: 'user-1', name: 'B'),
          updatedAt: sharedStamp,
        );
        remote.setSignedInUser('user-1');

        await engine.start();
        final rows = await env.db.select(env.db.customPlatforms).get();
        expect(rows.map((r) => r.id).toSet(), {'cp-a', 'cp-b'});
        final upgraded = await SyncCursorStore(env.db)
            .read('user-1', SyncTable.customPlatforms);
        expect(upgraded, SyncCursor(updatedAt: sharedStamp, lastId: 'cp-b'));
      },
    );

    test('advances pull cursor monotonically and does not skip peer rows between pull and push', () async {
      final acc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'main',
      );
      remote.nextVerifiedUserId = 'user-1';
      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      final s1 = remote.putRemoteSubscription(
        makeRemoteSub(id: 'peer-sub-1', accountId: acc.id),
      );
      await engine.syncNow();

      final cursors = SyncCursorStore(env.db);
      expect(
        await cursors.read('user-1', SyncTable.subscriptions),
        SyncCursor(updatedAt: s1.serverUpdatedAt!, lastId: 'peer-sub-1'),
      );

      final localSub = await env.subscriptions.upsert(makeDraft(acc.id));
      late SubscriptionDto peerDuringPush;
      remote.onBeforePushSubscriptions = () async {
        remote.onBeforePushSubscriptions = null;
        peerDuringPush = remote.putRemoteSubscription(
          makeRemoteSub(
            id: 'peer-sub-2',
            accountId: acc.id,
            planName: 'Enterprise',
          ),
        );
      };

      await engine.syncNow();
      expect(remote.subscriptions.containsKey(localSub.id), isTrue);

      await engine.syncNow();
      final homeIds = (await env.subscriptions.watchHome().first)
          .map((v) => v.subscription.id)
          .toSet();
      expect(homeIds, containsAll(['peer-sub-1', 'peer-sub-2', localSub.id]));
      final finalCursor = await cursors.read('user-1', SyncTable.subscriptions);
      expect(finalCursor, isNotNull);
      expect(
        finalCursor!.updatedAt.isBefore(peerDuringPush.serverUpdatedAt!),
        isFalse,
      );
    });

    test(
      'concurrent local edit during in-flight push stays dirty and pushes next',
      () async {
        final acc = await env.accounts.create(
          platformId: 'chatgpt',
          label: 'race',
        );
        final sub = await env.subscriptions.upsert(makeDraft(acc.id));
        await engine.start();
        await engine.verifyOtp('user@example.com', '123456');

        env.clock.current = DateTime.utc(2026, 12, 17, 10, 1);
        await env.subscriptions.upsert(
          makeDraft(acc.id, id: sub.id, planName: 'Edit-1'),
        );

        remote.onBeforePushSubscriptions = () async {
          remote.onBeforePushSubscriptions = null;
          env.clock.current = DateTime.utc(2026, 12, 17, 10, 2);
          await env.subscriptions.upsert(
            makeDraft(acc.id, id: sub.id, planName: 'Edit-2'),
          );
        };

        await engine.syncNow();
        final afterFirst = await (env.db.select(
          env.db.subscriptions,
        )..where((t) => t.id.equals(sub.id))).getSingle();
        expect(afterFirst.dirty, isTrue);
        expect(afterFirst.planName, 'Edit-2');

        await engine.syncNow();
        expect(remote.subscriptions[sub.id]!.planName, 'Edit-2');
        final afterSecond = await (env.db.select(
          env.db.subscriptions,
        )..where((t) => t.id.equals(sub.id))).getSingle();
        expect(afterSecond.dirty, isFalse);
      },
    );
  });

  group('[B-2] orphan subscription cursor guard & bounded compensating resync', () {
    test('stops cursor before missing-parent subscription and recovers both account and subscription via compensating pass', () async {
      final existingAcc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'existing',
      );
      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      // Seed 1 normal subscription first, then inject a race where a new
      // account + its subscription appear AFTER _pullAccounts finishes and
      // right BEFORE _pullSubscriptions runs!
      remote.putRemoteSubscription(
        makeRemoteSub(id: 'sub-1-ok', accountId: existingAcc.id),
      );
      remote.onBeforeFetchSubscriptions = () async {
        remote.onBeforeFetchSubscriptions = null;
        remote.putRemoteAccount(
          const AccountDto(
            id: 'acc-raced',
            userId: 'user-1',
            platformId: 'chatgpt',
            label: 'raced-account',
          ),
        );
        remote.putRemoteSubscription(
          makeRemoteSub(
            id: 'sub-2-raced',
            accountId: 'acc-raced',
            planName: 'Recovered',
          ),
        );
      };

      await engine.syncNow();

      // Both subscriptions and the raced account must be present locally!
      final subs = await env.db.select(env.db.subscriptions).get();
      expect(subs.map((s) => s.id).toSet(), {'sub-1-ok', 'sub-2-raced'});
      expect(await env.accounts.find('acc-raced'), isNotNull);

      final cursor = await SyncCursorStore(env.db)
          .read('user-1', SyncTable.subscriptions);
      expect(cursor?.lastId, 'sub-2-raced');
    });

    test('permanent remote orphan stops cleanly after bounded compensating pass without infinite loop or advancing cursor past orphan', () async {
      final existingAcc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'existing',
      );
      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      final good = remote.putRemoteSubscription(
        makeRemoteSub(id: 'sub-good', accountId: existingAcc.id),
      );
      remote.putRemoteSubscription(
        makeRemoteSub(id: 'sub-permanent-orphan', accountId: 'acc-missing'),
      );
      remote.fetchCursors.clear();

      await engine.syncNow();

      // Sync completed without looping forever; good row saved, orphan deferred.
      expect(engine.currentState, isA<SyncIdle>());
      final subs = await env.db.select(env.db.subscriptions).get();
      expect(subs.map((s) => s.id).toSet(), {'sub-good'});

      // Cursor stayed strictly at `sub-good`, never advancing past the orphan!
      final cursor = await SyncCursorStore(env.db)
          .read('user-1', SyncTable.subscriptions);
      expect(
        cursor,
        SyncCursor(updatedAt: good.serverUpdatedAt!, lastId: 'sub-good'),
      );

      // Exactly 2 subscription fetches: initial pass + 1 bounded compensating pass.
      final subFetches = remote.fetchCursors
          .where((e) => e.$1 == SyncTable.subscriptions)
          .length;
      expect(subFetches, 2);
    });
  });

  group('[B-3] signOut during in-flight pull / push race guards', () {
    test('signOut while pull RPC is suspended prevents writing remote rows and re-writing cleared cursors', () async {
      remote.setSignedInUser('user-1', email: 'alice@example.com');
      final fetchStarted = Completer<void>();
      final releaseFetch = Completer<void>();

      remote.putRemoteCustomPlatform(
        const CustomPlatformDto(
          id: 'cp-stale',
          userId: 'user-1',
          name: 'Stale',
        ),
      );
      remote.onBeforeFetchCustomPlatforms = () async {
        remote.onBeforeFetchCustomPlatforms = null;
        fetchStarted.complete();
        await releaseFetch.future;
      };

      final syncFuture = engine.start();
      await fetchStarted.future;

      // Sign out while the pull RPC is still in flight.
      await engine.signOut();
      expect(engine.currentState, const SyncState.signedOut());

      // Now let the in-flight RPC resolve.
      releaseFetch.complete();
      await syncFuture;

      expect(engine.currentState, const SyncState.signedOut());
      expect(await env.db.select(env.db.customPlatforms).get(), isEmpty);
      expect(
        await SyncCursorStore(env.db).read('user-1', SyncTable.customPlatforms),
        isNull,
      );
    });

    test('signOut while push RPC is suspended does not mutate local sync columns after sign-out', () async {
      final acc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'work',
      );
      final sub = await env.subscriptions.upsert(makeDraft(acc.id));

      await engine.start();
      await engine.verifyOtp('alice@example.com', '123456');

      // Edit locally so next sync pushes.
      await env.subscriptions.upsert(
        makeDraft(acc.id, id: sub.id, planName: 'Edited'),
      );
      final pushStarted = Completer<void>();
      final releasePush = Completer<void>();
      remote.onBeforePushSubscriptions = () async {
        remote.onBeforePushSubscriptions = null;
        pushStarted.complete();
        await releasePush.future;
      };

      final syncFuture = engine.syncNow();
      await pushStarted.future;

      await engine.signOut();
      releasePush.complete();
      await syncFuture;

      expect(engine.currentState, const SyncState.signedOut());
      // Row was NOT cleared of its dirty flag after signOut interrupted push.
      final row = await (env.db.select(
        env.db.subscriptions,
      )..where((t) => t.id.equals(sub.id))).getSingle();
      expect(row.dirty, isTrue);
    });
  });

  group('conflict resolution, emoji collision, and clean self-echo skip', () {
    test('newer remote wins over local dirty row while preserving local-only fields', () async {
      final acc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'work',
      );
      final lastRead = DateTime.utc(2026, 12, 17, 9, 30);
      await (env.db.update(
        env.db.accounts,
      )..where((t) => t.id.equals(acc.id))).write(
        AccountsCompanion(
          lastReadAt: Value(lastRead),
          readStatus: const Value(ReadStatus.ok),
        ),
      );

      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      await env.accounts.update(acc.copyWith(label: 'local-edit'));

      remote.putRemoteAccount(
        AccountDto(
          id: acc.id,
          userId: 'user-1',
          platformId: 'chatgpt',
          label: 'remote-winner',
          note: 'from ipad',
        ),
      );

      await engine.syncNow();

      final resolved = (await env.accounts.find(acc.id))!;
      expect(resolved.label, 'remote-winner');
      expect(resolved.note, 'from ipad');
      expect(resolved.sessionKey, acc.sessionKey);
      expect(resolved.lastReadAt, lastRead);
      expect(resolved.readStatus, ReadStatus.ok);
      expect(remote.accounts[acc.id]!.label, 'remote-winner');
    });

    test('resolves active account label collision with emoji safely without splitting surrogate pairs', () async {
      // 30 emojis = 60 UTF-16 code units (max Drift column length), every
      // character is a surrogate pair (2 UTF-16 code units).
      final emojiLabel = '🚀' * 30;
      final localAcc = await env.accounts.create(
        platformId: 'chatgpt',
        label: emojiLabel,
      );
      remote.putRemoteAccount(
        AccountDto(
          id: 'remote-acc-emoji',
          userId: 'user-1',
          platformId: 'chatgpt',
          label: emojiLabel,
        ),
      );

      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');
      expect(engine.currentState, isA<SyncIdle>());

      final accounts = await env.accounts.watchByPlatform('chatgpt').first;
      final localRow = accounts.singleWhere((a) => a.id == localAcc.id);
      expect(localRow.label.endsWith(' (本机)'), isTrue);
      expect(localRow.label.length, lessThanOrEqualTo(60));
      expect(localRow.label.runes.length, lessThanOrEqualTo(60));
      // Valid UTF-8 round-trip proves no broken surrogate pair.
      expect(() => utf8.encode(localRow.label), returnsNormally);
      expect(
        localRow.label.codeUnits
                .where((u) => u >= 0xD800 && u <= 0xDFFF)
                .length %
            2,
        0,
      );
    });

    test('skips redundant local write on clean self-echo (remoteUpdatedAt == localServerTime)', () async {
      final acc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'echo',
      );
      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      // Record syncedAt after initial push, advance clock, clear cursors so
      // the next pull re-fetches the exact same row at the same updated_at.
      final beforeRow = await (env.db.select(
        env.db.accounts,
      )..where((t) => t.id.equals(acc.id))).getSingle();
      await SyncCursorStore(env.db).clearAll();
      env.clock.current = DateTime.utc(2026, 12, 17, 11);

      var emissions = 0;
      final sub = env.accounts.watchByPlatform('chatgpt').listen((_) {
        emissions++;
      });
      addTearDown(sub.cancel);
      await pumpEventQueue();
      emissions = 0;

      await engine.syncNow();
      await pumpEventQueue();

      final afterRow = await (env.db.select(
        env.db.accounts,
      )..where((t) => t.id.equals(acc.id))).getSingle();
      // Clean echo skipped: syncedAt was NOT rewritten and stream did not re-emit.
      expect(afterRow.syncedAt, beforeRow.syncedAt);
      expect(emissions, 0);
    });
  });

  group('soft deletes', () {
    test('local delete pushes tombstone (never DELETE) and allows label reuse in same sync', () async {
      final a1 = await env.accounts.create(platformId: 'chatgpt', label: '工作号');
      final s1 = await env.subscriptions.upsert(makeDraft(a1.id));

      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      await env.accounts.delete(a1.id);
      final a2 = await env.accounts.create(platformId: 'chatgpt', label: '工作号');
      remote.pushOrder.clear();

      await engine.syncNow();

      expect(engine.currentState, isA<SyncIdle>());
      expect(remote.pushOrder, [
        'accounts:deleted',
        'accounts:active',
        'subscriptions',
      ]);
      expect(remote.accounts[a1.id]!.deletedAt, isNotNull);
      expect(remote.accounts[a2.id]!.deletedAt, isNull);
      expect(remote.subscriptions[s1.id]!.deletedAt, isNotNull);
    });

    test('remote account soft delete hides local rows and clears local WebView session', () async {
      final acc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'temp',
      );
      final sub = await env.subscriptions.upsert(makeDraft(acc.id));
      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      final deletedAt = DateTime.utc(2026, 12, 17, 11);
      remote.putRemoteAccount(
        AccountDto(
          id: acc.id,
          userId: 'user-1',
          platformId: 'chatgpt',
          label: 'temp',
          deletedAt: deletedAt,
        ),
      );
      remote.putRemoteSubscription(
        makeRemoteSub(
          id: sub.id,
          accountId: acc.id,
          planName: 'Plus',
          deletedAt: deletedAt,
        ),
      );

      await engine.syncNow();
      expect(await env.accounts.watchByPlatform('chatgpt').first, isEmpty);
      expect(await env.subscriptions.watchHome().first, isEmpty);
      expect(env.cleaner.cleared, [acc.sessionKey]);
    });
  });

  group('offline queue, retry backoff, error localization, and triggers', () {
    test('distinguishes offline vs cloudUnavailable and auto-retries queued changes on recovery', () async {
      final acc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'offline',
      );
      await env.subscriptions.upsert(makeDraft(acc.id));

      remote.queuedFailures.addAll([
        const SocketException('No route to host'),
        const SyncRemoteException(
          kind: SyncFailureKind.cloudUnavailable,
          message: 'Project paused',
          statusCode: 540,
        ),
      ]);

      final states = <SyncState>[];
      final sub = engine.watchState().listen(states.add);
      addTearDown(sub.cancel);

      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');
      expect(engine.currentState, isA<SyncOffline>());
      expect(engine.currentState.email, 'user@example.com');

      await Future<void>.delayed(const Duration(milliseconds: 160));

      expect(engine.currentState, isA<SyncIdle>());
      expect(engine.currentState.lastSyncedAt, isNotNull);
      expect(remote.accounts.containsKey(acc.id), isTrue);
      expect(remote.subscriptions, hasLength(1));
      expect(states.any((s) => s is SyncOffline), isTrue);
      expect(states.any((s) => s is SyncCloudUnavailable), isTrue);
      expect(states.last, isA<SyncIdle>());
    });

    test('exposes friendly Chinese message in SyncError instead of raw SQL/PostgREST text', () async {
      remote.setSignedInUser('user-1', email: 'user@example.com');
      await engine.start();

      remote.queuedFailures.add(
        const PostgrestException(
          message: 'duplicate key value violates unique constraint "accounts_label_unique"',
          code: '23505',
        ),
      );
      await engine.syncNow();

      final state = engine.currentState;
      expect(state, isA<SyncError>());
      final err = state as SyncError;
      expect(err.message, '同步失败，请稍后重试');
      expect(err.message, isNot(contains('accounts_label_unique')));
    });

    test('PGRST303 expired JWT transitions cleanly to signedOut', () async {
      remote.setSignedInUser('user-1', email: 'user@example.com');
      await engine.start();
      expect(engine.currentState, isA<SyncIdle>());

      remote.queuedFailures.add(
        const PostgrestException(message: 'JWT expired', code: 'PGRST303'),
      );
      await engine.syncNow();
      expect(engine.currentState, const SyncState.signedOut());
      expect(remote.activeRealtimeSubscriptions, 0);
    });

    test('triggers sync on debounced local write, realtime event, and foreground resume', () async {
      final acc = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'live',
      );
      await engine.start();
      await engine.verifyOtp('user@example.com', '123456');

      final sub = await env.subscriptions.upsert(makeDraft(acc.id));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(remote.subscriptions.containsKey(sub.id), isTrue);

      remote.putRemoteCustomPlatform(
        const CustomPlatformDto(id: 'rt-1', userId: 'user-1', name: 'Cursor'),
      );
      remote.emitRealtime(SyncTable.customPlatforms);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final platforms = await env.platforms.watchAll().first;
      expect(platforms.any((p) => p.id == 'rt-1'), isTrue);

      remote.putRemoteCustomPlatform(
        const CustomPlatformDto(id: 'fg-1', userId: 'user-1', name: 'Vercel'),
      );
      await engine.onResumed();
      final afterResume = await env.platforms.watchAll().first;
      expect(afterResume.any((p) => p.id == 'fg-1'), isTrue);
    });
  });
}
