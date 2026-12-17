import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/local/custom_platform_style.dart';
import 'package:subtrack/data/local/drift_cost_summary_service.dart';
import 'package:subtrack/data/local/drift_device_settings_store.dart';
import 'package:subtrack/data/local/local_user_backfill.dart';
import 'package:subtrack/data/local/row_mappers.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/reminder_settings.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/services/draft_validation_exception.dart';
import 'package:subtrack/domain/value_objects/alert_level.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/money.dart';
import 'package:subtrack/domain/value_objects/monthly_total.dart';
import 'package:subtrack/shared/stable_hash.dart';

import '../../support/factories.dart';
import 'local_test_env.dart';

void main() {
  late LocalTestEnv env;

  setUp(() => env = LocalTestEnv());
  tearDown(() => env.dispose());

  Future<Account> account([String label = '工作号']) =>
      env.accounts.create(platformId: 'chatgpt', label: label);

  SubscriptionDraft draft(
    String accountId, {
    String? id,
    int priceMinor = 2000,
    String currency = 'USD',
    BillingCycle cycle = BillingCycle.monthly,
    String anchor = '2026-12-20',
    String? due,
    Set<String> edited = const {},
  }) => SubscriptionDraft(
    id: id,
    accountId: accountId,
    planName: 'Plus',
    priceMinor: priceMinor,
    currency: currency,
    cycle: cycle,
    anchorDate: d(anchor),
    nextDueDate: due == null ? null : d(due),
    editedFields: edited,
  );

  group('platforms', () {
    test('built-ins first, then custom platforms', () async {
      final custom = await env.platforms.addCustom(name: '  网易云音乐 ');
      expect(custom.isCustom, isTrue);
      expect(custom.name, '网易云音乐');
      expect(custom.monogram, '网');
      final (light, dark) = customPlatformColors('网易云音乐');
      expect((custom.colorLight, custom.colorDark), (light, dark));
      final all = await env.platforms.watchAll().first;
      expect(all.map((p) => p.id), ['chatgpt', custom.id]);
    });

    test('custom colour is stable per name and monogram upper-cases', () {
      expect(customPlatformColors('Netflix'), customPlatformColors('netflix '));
      expect(customPlatformMonogram('netflix'), 'N');
      expect(customPlatformMonogram(''), '?');
      expect(fnv1a32('a'), 0xe40c292c);
    });

    test('empty name is rejected', () {
      expect(() => env.platforms.addCustom(name: '  '), throwsArgumentError);
    });
  });

  group('accounts', () {
    test('create, unsigned user, local session key, timestamps', () async {
      final a = await account();
      expect(a.userId, isNull);
      expect(a.sessionKey, isNotEmpty);
      expect(a.localUpdatedAt, env.clock.current.toUtc());
      expect(a.serverUpdatedAt, isNull);
      expect(await env.accounts.watchByPlatform('chatgpt').first, [a]);
      expect(await env.accounts.watchByPlatform('claude').first, isEmpty);
    });

    test('labels are unique per platform among live accounts', () async {
      await account('工作号');
      expect(() => account('工作号'), throwsArgumentError);
      expect(() => account(' 工作号 '), throwsArgumentError);
      await env.accounts.create(platformId: 'claude', label: '工作号');
      expect(() => account(''), throwsArgumentError);
    });

    test('update changes only label and note, and checks duplicates', () async {
      final a = await account('A');
      await account('B');
      await env.accounts.update(
        a.copyWith(label: 'C', note: 'n', platformId: 'claude'),
      );
      final updated = (await env.accounts.find(a.id))!;
      expect(
        (updated.label, updated.note, updated.platformId),
        ('C', 'n', 'chatgpt'),
      );
      expect(
        () => env.accounts.update(updated.copyWith(label: 'B')),
        throwsArgumentError,
      );
    });

    test('delete soft-deletes subscriptions and clears the session', () async {
      final a = await account();
      final s = await env.subscriptions.upsert(draft(a.id));
      await env.accounts.delete(a.id);
      expect(env.cleaner.cleared, [a.sessionKey]);
      expect(await env.accounts.watchByPlatform('chatgpt').first, isEmpty);
      expect(await env.subscriptions.watchHome().first, isEmpty);
      final row = await (env.db.select(
        env.db.subscriptions,
      )..where((t) => t.id.equals(s.id))).getSingle();
      expect(row.deletedAt, isNotNull);
      expect(row.dirty, isTrue);
      // The label can be reused after delete.
      await account();
    });

    test('a failing session clear does not undo the delete', () async {
      final a = await account();
      env.cleaner.fail = true;
      await env.accounts.delete(a.id);
      expect(await env.accounts.find(a.id), isNull);
    });
  });

  group('subscriptions', () {
    test('empty home list', () async {
      expect(await env.subscriptions.watchHome().first, isEmpty);
    });

    test('upsert derives nextDueDate from anchor and cycle', () async {
      final a = await account();
      final s = await env.subscriptions.upsert(
        draft(a.id, anchor: '2026-10-31'),
      );
      expect(s.nextDueDate, d('2026-12-31'));
      expect(s.source, DataSource.manual);
      expect(s.userId, isNull);
      final explicit = await env.subscriptions.upsert(
        draft(a.id, anchor: '2026-10-31', due: '2027-01-05'),
      );
      expect(explicit.nextDueDate, d('2027-01-05'));
    });

    test('upsert validates the draft and the account', () async {
      final a = await account();
      await expectLater(
        env.subscriptions.upsert(draft(a.id, priceMinor: -1)),
        throwsA(isA<DraftValidationException>()),
      );
      await expectLater(
        env.subscriptions.upsert(draft('missing')),
        throwsArgumentError,
      );
    });

    test(
      'editing keeps source and server time, merges manual fields',
      () async {
        final a = await account();
        final s = await env.subscriptions.upsert(
          draft(a.id, edited: {'planName'}),
        );
        final server = DateTime.utc(2026, 12, 17, 1, 2, 3, 456, 789);
        await (env.db.update(
          env.db.subscriptions,
        )..where((t) => t.id.equals(s.id))).write(
          SubscriptionsCompanion(
            source: const Value(DataSource.webReader),
            serverUpdatedAt: Value(server),
            dirty: const Value(false),
          ),
        );
        env.clock.current = DateTime(2026, 12, 18, 9);
        final edited = await env.subscriptions.upsert(
          draft(a.id, id: s.id, priceMinor: 2500, edited: {'priceMinor'}),
        );
        expect(edited.source, DataSource.webReader);
        expect(edited.manualFields, {'planName', 'priceMinor'});
        expect(edited.serverUpdatedAt, server);
        final row = await (env.db.select(
          env.db.subscriptions,
        )..where((t) => t.id.equals(s.id))).getSingle();
        // Microseconds survive the text storage.
        expect(row.serverUpdatedAt, server);
        expect(row.localUpdatedAt, DateTime(2026, 12, 18, 9).toUtc());
        expect(row.dirty, isTrue);
      },
    );

    test('home is sorted by due date, then price descending', () async {
      final a = await account();
      await env.subscriptions.upsert(draft(a.id, due: '2026-12-25'));
      await env.subscriptions.upsert(
        draft(a.id, due: '2026-12-19', priceMinor: 100),
      );
      await env.subscriptions.upsert(
        draft(a.id, due: '2026-12-19', priceMinor: 900),
      );
      final views = await env.subscriptions.watchHome().first;
      expect(views.map((v) => v.subscription.priceMinor), [900, 100, 2000]);
      expect(views.first.daysLeft, 2);
      expect(views.first.alertLevel, AlertLevel.danger);
      expect(views.last.alertLevel, AlertLevel.ok);
      expect(views.first.platform.name, 'ChatGPT');
      expect(views.first.account.id, a.id);
    });

    test('unknown price: view has no monthly cost and is not summed', () async {
      final a = await account();
      await env.subscriptions.upsert(draft(a.id, due: '2026-12-30'));
      await env.db
          .into(env.db.subscriptions)
          .insert(
            sub(
              id: 'unknown',
              accountId: a.id,
              priceMinor: null,
              currency: null,
              nextDueDate: d('2026-12-28'),
            ).toCompanion(),
          );
      final views = await env.subscriptions.watchHome().first;
      expect(views.first.subscription.id, 'unknown');
      expect(views.first.monthlyCostMinor, isNull);
      expect(views.last.monthlyCostMinor, 2000);
      final totals = await DriftCostSummaryService(env.subscriptions)
          .watchMonthlyTotals()
          .first;
      expect(totals, [
        const MonthlyTotal(
          total: Money(priceMinor: 2000, currency: 'USD'),
          subscriptionCount: 1,
        ),
      ]);
    });

    test('the database rejects half-known prices', () async {
      final a = await account();
      await expectLater(
        env.db
            .into(env.db.subscriptions)
            .insert(
              SubscriptionsCompanion.insert(
                id: 'bad',
                accountId: a.id,
                priceMinor: const Value(100),
                cycleUnit: CycleUnit.month,
                anchorDate: d('2027-01-01'),
                nextDueDate: d('2027-01-01'),
                localUpdatedAt: DateTime.utc(2026),
              ),
            ),
        throwsA(isA<Exception>()),
      );
    });

    test('views refresh after a write and at midnight', () async {
      final a = await account();
      final s = await env.subscriptions.upsert(draft(a.id, due: '2026-12-21'));
      final stream = env.subscriptions.watch(s.id);
      final seen = <int?>[];
      final sub = stream.listen((v) => seen.add(v?.daysLeft));
      await pumpEventQueue();
      env.advanceTo(DateTime(2026, 12, 18, 0, 0, 5));
      await pumpEventQueue();
      await env.subscriptions.delete(s.id);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [4, 3, null]);
    });

    test('a platform missing from the catalog gets a placeholder', () async {
      final a = await env.accounts.create(platformId: 'gone', label: 'x');
      await env.subscriptions.upsert(draft(a.id));
      final view = (await env.subscriptions.watchHome().first).single;
      expect(view.platform.id, 'gone');
      expect(view.platform.monogram, '?');
    });

    test('renewOnePeriod follows the anchor, marks nextDueDate manual and '
        'returns the previous due date', () async {
      final a = await account();
      final s = await env.subscriptions.upsert(
        draft(a.id, anchor: '2027-01-31', due: '2027-01-31'),
      );
      expect(await env.subscriptions.renewOnePeriod(s.id), d('2027-01-31'));
      expect(await env.subscriptions.renewOnePeriod(s.id), d('2027-02-28'));
      final view = (await env.subscriptions.watch(s.id).first)!;
      expect(view.subscription.nextDueDate, d('2027-03-31'));
      expect(view.subscription.manualFields, contains('nextDueDate'));
      await expectLater(
        env.subscriptions.renewOnePeriod('missing'),
        throwsArgumentError,
      );
    });

    test('renewOnePeriod works with an unknown price', () async {
      final a = await account();
      await env.db
          .into(env.db.subscriptions)
          .insert(
            sub(
              id: 'unknown',
              accountId: a.id,
              priceMinor: null,
              currency: null,
              nextDueDate: d('2026-12-20'),
            ).toCompanion(),
          );
      expect(
        await env.subscriptions.renewOnePeriod('unknown'),
        d('2026-12-20'),
      );
      final view = (await env.subscriptions.watch('unknown').first)!;
      expect(view.subscription.nextDueDate, d('2027-01-20'));
    });

    test('setNextDueDate undoes a renewal and is a manual edit', () async {
      final a = await account();
      final s = await env.subscriptions.upsert(draft(a.id, due: '2026-12-20'));
      await (env.db.update(env.db.subscriptions)
            ..where((t) => t.id.equals(s.id)))
          .write(const SubscriptionsCompanion(dirty: Value(false)));
      final before = await env.subscriptions.renewOnePeriod(s.id);
      env.clock.current = DateTime(2026, 12, 17, 11);
      await env.subscriptions.setNextDueDate(s.id, before);
      final row = await (env.db.select(
        env.db.subscriptions,
      )..where((t) => t.id.equals(s.id))).getSingle();
      expect(row.nextDueDate, d('2026-12-20'));
      expect(row.manualFields, contains('nextDueDate'));
      expect(row.dirty, isTrue);
      expect(row.localUpdatedAt, DateTime(2026, 12, 17, 11).toUtc());
      await expectLater(
        env.subscriptions.setNextDueDate('missing', before),
        throwsArgumentError,
      );
    });

    test('rollOverdue renews or expires overdue subscriptions', () async {
      final a = await account();
      final renew = await env.subscriptions.upsert(
        draft(a.id, anchor: '2026-08-31', due: '2026-11-30'),
      );
      final expire = await env.subscriptions.upsert(
        draft(a.id, due: '2026-12-01').copyWith(autoRenew: false),
      );
      final fine = await env.subscriptions.upsert(
        draft(a.id, due: '2026-12-17'),
      );
      expect(await env.subscriptions.rollOverdue(), 2);
      final byId = {
        for (final v in await env.subscriptions.watchHome().first)
          v.subscription.id: v.subscription,
      };
      expect(byId[renew.id]!.nextDueDate, d('2026-12-31'));
      expect(byId[expire.id]!.status, SubscriptionStatus.expired);
      expect(byId[expire.id]!.nextDueDate, d('2026-12-01'));
      expect(byId[fine.id], fine);
      expect(await env.subscriptions.rollOverdue(), 0);
    });

    test(
      'purgeDeleted removes old deleted rows with nothing to push',
      () async {
        final a = await account();
        final old = await env.subscriptions.upsert(draft(a.id));
        final recent = await env.subscriptions.upsert(draft(a.id));
        final pending = await env.subscriptions.upsert(draft(a.id));
        await env.subscriptions.delete(old.id);
        await (env.db.update(
          env.db.subscriptions,
        )..where((t) => t.id.equals(pending.id))).write(
          SubscriptionsCompanion(serverUpdatedAt: Value(DateTime.utc(2026))),
        );
        await env.subscriptions.delete(pending.id);
        env.clock.current = DateTime(2027, 1, 30);
        await env.subscriptions.delete(recent.id);
        await env.subscriptions.purgeDeleted();
        final ids = (await env.db.select(env.db.subscriptions).get())
            .map((r) => r.id)
            .toSet();
        // Never synced → purged; synced but dirty → kept until pushed.
        expect(ids, {recent.id, pending.id});
      },
    );
  });

  test('backfillLocalUserId assigns rows created while signed out', () async {
    final a = await account();
    await env.subscriptions.upsert(draft(a.id));
    await env.platforms.addCustom(name: 'X');
    expect(await backfillLocalUserId(env.db, 'user-1'), 3);
    expect((await env.accounts.find(a.id))!.userId, 'user-1');
    final s = (await env.subscriptions.watchHome().first).single;
    expect(s.subscription.userId, 'user-1');
    expect(await backfillLocalUserId(env.db, 'user-2'), 0);
    // New subscriptions inherit the account's user.
    final s2 = await env.subscriptions.upsert(draft(a.id));
    expect(s2.userId, 'user-1');
  });

  test('device settings store reminder settings', () async {
    final store = DriftDeviceSettingsStore(env.db);
    expect(await store.reminderSettings(), const ReminderSettings());
    const custom = ReminderSettings(offsets: [3, 1, 0], hour: 20, minute: 30);
    await store.saveReminderSettings(custom);
    expect(await store.reminderSettings(), custom);
    await env.db
        .into(env.db.deviceSettings)
        .insertOnConflictUpdate(
          DeviceSettingsCompanion.insert(key: 'reminder_settings', value: '{'),
        );
    expect(await store.reminderSettings(), const ReminderSettings());
    await store.putJson('x', {'a': 1});
    expect(await store.watchJson('x').first, {'a': 1});
    await store.putJson('x', null);
    expect(await store.watchJson('x').first, isNull);
  });
}
