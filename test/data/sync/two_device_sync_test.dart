import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/repositories/sync_state.dart';
import 'package:subtrack/data/sync/sync_engine.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

import '../local/local_test_env.dart';
import 'fake_sync_remote.dart';

void main() {
  test('two devices share existing records, recover offline edits and retain data on sign-out', () async {
    final server = FakeSyncRemote();
    addTearDown(server.dispose);
    final mac = LocalTestEnv();
    addTearDown(mac.dispose);
    final phone = LocalTestEnv();
    addTearDown(phone.dispose);

    // Both devices use the same server, but each has its own auth session.
    Future<SyncEngine> signIn(LocalTestEnv device) async {
      final auth = FakeSyncRemote();
      addTearDown(auth.dispose);
      final engine = SyncEngine(
        db: device.db,
        auth: auth,
        remote: server,
        clock: device.clock,
        sessionCleaner: device.cleaner,
        // Drive sync explicitly without relying on wall-clock timers.
        writeDebounce: const Duration(minutes: 1),
        retryDelays: const [],
      );
      addTearDown(engine.dispose);
      await engine.start();
      await engine.verifyOtp('user@example.com', auth.expectedOtp);
      expect(engine.currentState, isA<SyncIdle>());
      return engine;
    }

    final account = await mac.accounts.create(
      platformId: 'chatgpt',
      label: 'Work',
    );
    final draft = SubscriptionDraft(
      accountId: account.id,
      planName: 'Plus',
      priceMinor: 2000,
      currency: 'USD',
      cycle: BillingCycle.monthly,
      anchorDate: LocalDate(2026, 12, 1),
      nextDueDate: LocalDate(2027, 1, 1),
    );
    final original = await mac.subscriptions.upsert(draft);
    expect(original.userId, isNull);

    Future<void> expectHome(LocalTestEnv device, int priceMinor) async {
      final row = (await device.subscriptions.watchHome().first).single;
      expect(row.accountLabel, account.label);
      expect(row.subscription.id, original.id);
      expect(row.subscription.priceMinor, priceMinor);
      expect(row.subscription.nextDueDate, original.nextDueDate);
    }

    final macSync = await signIn(mac);
    expect(await phone.subscriptions.watchHome().first, isEmpty);
    final phoneSync = await signIn(phone);
    await expectHome(phone, 2000);

    server.persistentFailure = const SocketException('offline');
    await phone.subscriptions.upsert(
      draft.copyWith(id: original.id, priceMinor: 2500),
    );
    await phoneSync.syncNow();
    expect(phoneSync.currentState, isA<SyncOffline>());
    await expectHome(phone, 2500);
    expect(server.subscriptions.values.single.priceMinor, 2000);
    await expectHome(mac, 2000);

    server.persistentFailure = null;
    await phoneSync.onResumed();
    expect(phoneSync.currentState, isA<SyncIdle>());
    expect(server.subscriptions.values.single.priceMinor, 2500);
    await macSync.syncNow();
    await expectHome(mac, 2500);

    await phoneSync.signOut();
    expect(phoneSync.currentState, isA<SyncSignedOut>());
    await expectHome(phone, 2500);
    expect(macSync.currentState, isA<SyncIdle>());
    expect(server.subscriptions.values.single.priceMinor, 2500);
  });
}
