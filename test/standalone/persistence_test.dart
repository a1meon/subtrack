import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/appearance.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/sync_state.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/features/settings/sync_preview.dart';
import 'package:subtrack/standalone/local_replica.dart';
import 'package:subtrack/standalone/local_session.dart';

Future<LocalSession> openTrial(Directory d) async =>
    LocalSession.open(d, await manualCatalog());
Future<void> connect(LocalSession s) =>
    s.providers.read(syncPreviewProvider)!.connect();

SubscriptionDraft plan(String account, {String? id, int minor = 1200}) =>
    SubscriptionDraft(
      id: id,
      accountId: account,
      planName: 'Studio',
      priceMinor: minor,
      currency: 'CNY',
      cycle: BillingCycle.monthly,
      anchorDate: LocalDate(2034, 1, 1),
      nextDueDate: LocalDate(2034, 2, 1),
    );

Future<void> seedTrial(Directory d) async {
  final phone = await openTrial(d);
  try {
    final p = phone.providers;
    expect(phone.engine.currentState, isA<SyncSignedOut>());
    expect(
      (await p.read(platformRepositoryProvider).watchAll().first).length,
      36,
    );
    expect(
      await p.read(subscriptionRepositoryProvider).watchHome().first,
      isEmpty,
    );
    final platform = await p
        .read(platformRepositoryProvider)
        .addCustom(
          name: 'Studio Test',
          category: PlatformCategory.design,
          iconEmoji: '🎨',
        );
    final a = await p
        .read(accountRepositoryProvider)
        .create(platformId: platform.id, label: 'Work');
    final repo = p.read(subscriptionRepositoryProvider);
    final first = await repo.upsert(plan(a.id));
    await repo.setCategory(first.id, PlatformCategory.design);
    await p.read(deviceSettingsStoreProvider).putJson(appearanceSettingsKey, {
      'mode': 'dark',
    });
    expect(await phone.engine.watchPendingCount().first, 3);
    expect(
      await File.fromUri(d.uri.resolve('sync-simulation.sqlite')).exists(),
      isFalse,
    );
    await connect(phone);
    expect(phone.engine.currentState, isA<SyncIdle>());
    expect(await phone.engine.watchPendingCount().first, 0);
    phone.replica.offline.value = true;
    await repo.upsert(plan(a.id, id: first.id, minor: 1750));
    await phone.engine.syncNow();
    expect(phone.engine.currentState, isA<SyncOffline>());
    expect(await phone.engine.watchPendingCount().first, 1);
    await phone.engine.signOut();
    expect((await repo.watchHome().first).single.subscription.priceMinor, 1750);
  } finally {
    await phone.close();
  }
}

Future<void> reopenTrial(Directory d) async {
  final phone = await openTrial(d);
  try {
    final p = phone.providers;
    final repo = p.read(subscriptionRepositoryProvider);
    expect(phone.engine.currentState, isA<SyncSignedOut>());
    expect(phone.identity.currentSession, isNull);
    final saved = (await repo.watchHome().first).single;
    expect(saved.platform.name, 'Studio Test');
    expect(saved.platform.category, PlatformCategory.design);
    expect(saved.accountLabel, 'Work');
    expect(saved.subscription.priceMinor, 1750);
    expect(saved.subscription.nextDueDate, LocalDate(2034, 2, 1));
    expect(
      (await p
          .read(deviceSettingsStoreProvider)
          .watchJson(appearanceSettingsKey)
          .first)!['mode'],
      'dark',
    );
    expect(await phone.engine.watchPendingCount().first, 1);
    final id = DemoIdentity.user.userId;
    expect(
      (await phone.replica.fetchSubscriptions(userId: id)).single.priceMinor,
      1200,
    );
    await connect(phone);
    await phone.engine.syncNow();
    expect(await phone.engine.watchPendingCount().first, 0);
    expect(
      (await phone.replica.fetchSubscriptions(userId: id)).single.priceMinor,
      1750,
    );
    expect(
      (await phone.replica.fetchAccounts(userId: id)).single.toRemoteJson(),
      isNot(contains('session_key')),
    );
    expect(
      (await phone.replica.fetchCustomPlatforms(userId: id)).single.name,
      'Studio Test',
    );
    expect((await repo.watchHome().first).length, 1);
    expect(
      (await phone.db.customSelect('PRAGMA integrity_check').getSingle())
          .data
          .values
          .single,
      'ok',
    );
  } finally {
    await phone.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('subtrack-trial-');
  });
  tearDown(() async {
    await root.delete(recursive: true);
  });
  test('reopen both SQLite files, resume pending changes and keep demo login ephemeral', () async {
    await seedTrial(root);
    await reopenTrial(root);
  });
  test(
    'a pending soft deletion survives restart and is acknowledged once',
    () async {
      await seedTrial(root);
      final s = await openTrial(root);
      final repo = s.providers.read(subscriptionRepositoryProvider);
      final id = (await repo.watchHome().first).single.subscription.id;
      await repo.delete(id);
      expect(await repo.watchHome().first, isEmpty);
      await s.close();
      final next = await openTrial(root);
      addTearDown(next.close);
      expect(await next.engine.watchPendingCount().first, 1);
      await connect(next);
      await next.engine.syncNow();
      expect(
        await next.providers
            .read(subscriptionRepositoryProvider)
            .watchHome()
            .first,
        isEmpty,
      );
      expect(await next.engine.watchPendingCount().first, 0);
      expect(
        (await next.replica.fetchSubscriptions(
          userId: DemoIdentity.user.userId,
        )).single.deletedAt,
        isNotNull,
      );
    },
  );
  test('the second device starts empty and pulls across a new connection without device settings', () async {
    await seedTrial(root);
    final s = await openTrial(root);
    await connect(s);
    await s.close();
    final other = await root.createTemp('other-device-');
    await File.fromUri(root.uri.resolve('sync-simulation.sqlite'))
        .copy(other.uri.resolve('sync-simulation.sqlite').toFilePath());
    final fresh = await openTrial(other);
    addTearDown(fresh.close);
    final repo = fresh.providers.read(subscriptionRepositoryProvider);
    expect(await repo.watchHome().first, isEmpty);
    await connect(fresh);
    expect((await repo.watchHome().first).single.subscription.priceMinor, 1750);
    expect(
      await fresh.providers
          .read(deviceSettingsStoreProvider)
          .watchJson(appearanceSettingsKey)
          .first,
      isNull,
    );
    expect(await fresh.engine.watchPendingCount().first, 0);
  });
  test('a damaged replica never blocks opening the primary ledger', () async {
    await File.fromUri(root.uri.resolve('sync-simulation.sqlite'))
        .writeAsString('not a database');
    final s = await openTrial(root);
    addTearDown(s.close);
    final a = await s.providers
        .read(accountRepositoryProvider)
        .create(platformId: 'claude', label: 'Test');
    final repo = s.providers.read(subscriptionRepositoryProvider);
    await repo.upsert(plan(a.id));
    await connect(s);
    expect(s.engine.currentState, isA<SyncError>());
    expect(await repo.watchHome().first, hasLength(1));
    expect(await s.engine.watchPendingCount().first, 2);
  });
}
