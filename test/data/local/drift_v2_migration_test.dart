import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/local/drift_account_repository.dart';
import 'package:subtrack/data/local/drift_platform_repository.dart';
import 'package:subtrack/data/local/drift_subscription_repository.dart';
import 'package:subtrack/data/local/row_mappers.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/quota_unit.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

import 'local_test_env.dart';

/// Exact V1 SQLite schema DDL from Drift schemaVersion 1, seeded with real
/// user rows before opening [AppDatabase] (schemaVersion 2) to verify lossless
/// onUpgrade migration.
const _v1CreateStatements = <String>[
  '''
  CREATE TABLE custom_platforms (
    id TEXT NOT NULL PRIMARY KEY,
    user_id TEXT NULL,
    name TEXT NOT NULL,
    monogram TEXT NULL,
    icon_emoji TEXT NULL,
    homepage_url TEXT NULL,
    local_icon_path TEXT NULL,
    local_updated_at TEXT NOT NULL,
    server_updated_at TEXT NULL,
    deleted_at TEXT NULL,
    dirty INTEGER NOT NULL DEFAULT 1 CHECK (dirty IN (0, 1)),
    synced_at TEXT NULL
  );
  ''',
  '''
  CREATE TABLE accounts (
    id TEXT NOT NULL PRIMARY KEY,
    user_id TEXT NULL,
    platform_id TEXT NOT NULL,
    label TEXT NOT NULL,
    note TEXT NULL,
    session_key TEXT NOT NULL,
    last_read_at TEXT NULL,
    read_status TEXT NOT NULL DEFAULT 'never',
    local_updated_at TEXT NOT NULL,
    server_updated_at TEXT NULL,
    deleted_at TEXT NULL,
    dirty INTEGER NOT NULL DEFAULT 1 CHECK (dirty IN (0, 1)),
    synced_at TEXT NULL
  );
  ''',
  '''
  CREATE TABLE subscriptions (
    id TEXT NOT NULL PRIMARY KEY,
    user_id TEXT NULL,
    account_id TEXT NOT NULL REFERENCES accounts (id),
    plan_name TEXT NOT NULL DEFAULT '',
    price_minor INTEGER NULL,
    currency TEXT NULL,
    cycle_unit TEXT NOT NULL,
    cycle_count INTEGER NOT NULL DEFAULT 1,
    anchor_date TEXT NOT NULL,
    next_due_date TEXT NOT NULL,
    auto_renew INTEGER NOT NULL DEFAULT 1 CHECK (auto_renew IN (0, 1)),
    status TEXT NOT NULL DEFAULT 'active',
    source TEXT NOT NULL DEFAULT 'manual',
    manual_fields TEXT NOT NULL DEFAULT '[]',
    reminder_offsets TEXT NULL,
    note TEXT NULL,
    local_updated_at TEXT NOT NULL,
    server_updated_at TEXT NULL,
    deleted_at TEXT NULL,
    dirty INTEGER NOT NULL DEFAULT 1 CHECK (dirty IN (0, 1)),
    synced_at TEXT NULL,
    CHECK ((price_minor IS NULL) = (currency IS NULL)),
    CHECK (price_minor IS NULL OR price_minor >= 0),
    CHECK (cycle_count BETWEEN 1 AND 120)
  );
  ''',
  '''
  CREATE TABLE device_settings (
    "key" TEXT NOT NULL PRIMARY KEY,
    value TEXT NOT NULL
  );
  ''',
  'CREATE UNIQUE INDEX accounts_label_unique ON accounts (platform_id, label) WHERE deleted_at IS NULL;',
  'CREATE INDEX subscriptions_next_due ON subscriptions (next_due_date) WHERE deleted_at IS NULL;',
  'CREATE INDEX subscriptions_account ON subscriptions (account_id);',
];

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Drift v1 -> v2 lossless migration', () {
    test(
      'preserves all v1 data, backfills V2 defaults, and supports V2 writes',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'subtrack_v1_v2_mig_',
        );
        addTearDown(() => tempDir.delete(recursive: true));
        final dbFile = File('${tempDir.path}/subtrack.sqlite');

        // 1. Create a genuine v1 SQLite database and seed rows.
        final v1Db = NativeDatabase(
          dbFile,
          setup: (raw) {
            raw.execute('PRAGMA foreign_keys = ON;');
            for (final sql in _v1CreateStatements) {
              raw.execute(sql);
            }
            raw.execute('''
              INSERT INTO custom_platforms
                (id, user_id, name, monogram, icon_emoji, homepage_url, local_icon_path, local_updated_at, dirty)
              VALUES
                ('cp-v1', 'u-1', 'Legacy Tool', 'LT', '🔧', 'https://legacy.example', '/tmp/icon.png', '2026-12-01T00:00:00.000Z', 0);
            ''');
            raw.execute('''
              INSERT INTO accounts
                (id, user_id, platform_id, label, note, session_key, read_status, local_updated_at, dirty)
              VALUES
                ('acc-v1', 'u-1', 'cp-v1', '主号', 'old note', 'sess-v1-uuid', 'ok', '2026-12-01T00:00:00.000Z', 0);
            ''');
            raw.execute('''
              INSERT INTO subscriptions
                (id, user_id, account_id, plan_name, price_minor, currency, cycle_unit, cycle_count,
                 anchor_date, next_due_date, auto_renew, status, source, manual_fields, reminder_offsets,
                 note, local_updated_at, dirty)
              VALUES
                ('sub-v1', 'u-1', 'acc-v1', 'Pro', 2000, 'USD', 'month', 1,
                 '2026-12-01', '2027-01-01', 1, 'active', 'webReader', '["planName"]', '[3,1]',
                 'keep me', '2026-12-01T00:00:00.000Z', 0);
            ''');
            raw.execute('''
              INSERT INTO device_settings ("key", value)
              VALUES ('appearance', '{"mode":"light"}');
            ''');
            raw.execute('PRAGMA user_version = 1;');
          },
        );
        // Trigger file creation & close before opening with AppDatabase v2.
        await v1Db.ensureOpen(_NoopQueryExecutorUser());
        await v1Db.close();

        // 2. Open the existing v1 database with AppDatabase (schemaVersion 2).
        final db = AppDatabase(NativeDatabase(dbFile));
        addTearDown(db.close);

        // 3. Verify all v1 rows survived with expected V2 defaults.
        final cp = await (db.select(
          db.customPlatforms,
        )..where((t) => t.id.equals('cp-v1'))).getSingle();
        expect(cp.name, 'Legacy Tool');
        expect(cp.localIconPath, '/tmp/icon.png');
        expect(cp.category, PlatformCategory.other);
        expect(cp.readChannel, isNull);

        final sub = (await (db.select(
          db.subscriptions,
        )..where((t) => t.id.equals('sub-v1'))).getSingle()).toEntity();
        expect(sub.planName, 'Pro');
        expect(sub.priceMinor, 2000);
        expect(sub.currency, 'USD');
        expect(sub.source, DataSource.webReader);
        expect(sub.manualFields, {'planName'});
        expect(sub.reminderOffsets, [3, 1]);
        expect(sub.note, 'keep me');
        expect(sub.isBundled, isFalse);
        expect(sub.bundledWith, isNull);
        expect(sub.noExpiry, isFalse);
        expect(sub.quotaUnit, isNull);
        expect(sub.quotaUsed, isNull);
        expect(sub.quotaTotal, isNull);
        expect(sub.quotaCurrency, isNull);

        final setting = await (db.select(
          db.deviceSettings,
        )..where((t) => t.key.equals('appearance'))).getSingle();
        expect(setting.value, '{"mode":"light"}');

        // 4. Verify V2 writes work on the upgraded database.
        final clock = TestClock(DateTime.utc(2026, 12, 17, 10));
        final platforms = DriftPlatformRepository(
          db: db,
          loadBuiltIns: () async => const [chatgpt],
          clock: clock,
        );
        final accounts = DriftAccountRepository(
          db: db,
          sessionCleaner: FakeSessionCleaner(),
          clock: clock,
        );
        final subs = DriftSubscriptionRepository(
          db: db,
          platforms: platforms,
          clock: clock,
        );

        final vpnPlat = await platforms.addCustom(
          name: 'My Airport',
          homepageUrl: 'https://panel.example.com',
          category: PlatformCategory.vpn,
          readChannel: ReadChannel.subUrl,
        );
        expect(vpnPlat.category, PlatformCategory.vpn);
        expect(vpnPlat.readChannel, ReadChannel.subUrl);

        final vpnAcc = await accounts.create(
          platformId: vpnPlat.id,
          label: '主力节点',
        );
        final vpnSub = await subs.upsert(
          SubscriptionDraft(
            accountId: vpnAcc.id,
            planName: '不限时 500G',
            priceMinor: 9900,
            currency: 'CNY',
            cycle: BillingCycle.monthly,
            anchorDate: LocalDate(2026, 12, 17),
            noExpiry: true,
            quotaUnit: QuotaUnit.bytes,
            quotaUsed: 1024 * 1024 * 1024,
            quotaTotal: 500 * 1024 * 1024 * 1024,
          ),
        );
        expect(vpnSub.noExpiry, isTrue);
        expect(vpnSub.quotaUnit, QuotaUnit.bytes);
        expect(vpnSub.quotaUsed, 1024 * 1024 * 1024);
        expect(vpnSub.quotaTotal, 500 * 1024 * 1024 * 1024);

        final bundledSub = await subs.upsert(
          SubscriptionDraft(
            accountId: 'acc-v1',
            planName: '优酷 VIP',
            priceMinor: 0,
            currency: 'CNY',
            cycle: BillingCycle.yearly,
            anchorDate: LocalDate(2026, 12, 17),
            isBundled: true,
            bundledWith: '88VIP',
          ),
        );
        expect(bundledSub.isBundled, isTrue);
        expect(bundledSub.bundledWith, '88VIP');
      },
    );

    test(
      'fresh v2 database enforces SQLite CHECK constraints on quota and source',
      () async {
        final env = LocalTestEnv();
        addTearDown(env.dispose);

        final acc = await env.accounts.create(
          platformId: 'chatgpt',
          label: '测试号',
        );

        // Valid balance_minor with quota_currency succeeds.
        await env.db
            .into(env.db.subscriptions)
            .insert(
              SubscriptionsCompanion.insert(
                id: 'sub-balance-ok',
                accountId: acc.id,
                cycleUnit: CycleUnit.month,
                anchorDate: LocalDate(2026, 12, 17),
                nextDueDate: LocalDate(2026, 12, 17),
                source: const Value(DataSource.apiKey),
                noExpiry: const Value(true),
                quotaUnit: const Value(QuotaUnit.balanceMinor),
                quotaTotal: const Value(5000),
                quotaCurrency: const Value('CNY'),
                localUpdatedAt: DateTime.utc(2026, 12, 17),
              ),
            );

        // Invalid: balance_minor without quota_currency violates CHECK.
        await expectLater(
          () => env.db.customStatement('''
          INSERT INTO subscriptions
            (id, account_id, cycle_unit, anchor_date, next_due_date, quota_unit, quota_total, local_updated_at)
          VALUES
            ('sub-bad-1', '${acc.id}', 'month', '2026-12-17', '2026-12-17', 'balance_minor', 5000, '2026-12-17T00:00:00Z')
        '''),
          throwsA(isA<SqliteException>()),
        );

        // Invalid: quota_used set when quota_unit is null violates CHECK.
        await expectLater(
          () => env.db.customStatement('''
          INSERT INTO subscriptions
            (id, account_id, cycle_unit, anchor_date, next_due_date, quota_used, local_updated_at)
          VALUES
            ('sub-bad-2', '${acc.id}', 'month', '2026-12-17', '2026-12-17', 100, '2026-12-17T00:00:00Z')
        '''),
          throwsA(isA<SqliteException>()),
        );

        // Invalid: negative quota_total violates CHECK.
        await expectLater(
          () => env.db.customStatement('''
          INSERT INTO subscriptions
            (id, account_id, cycle_unit, anchor_date, next_due_date, quota_unit, quota_total, local_updated_at)
          VALUES
            ('sub-bad-3', '${acc.id}', 'month', '2026-12-17', '2026-12-17', 'bytes', -1, '2026-12-17T00:00:00Z')
        '''),
          throwsA(isA<SqliteException>()),
        );

        // Invalid: custom_platforms.read_channel storing a URL violates CHECK.
        await expectLater(
          () => env.db.customStatement('''
          INSERT INTO custom_platforms
            (id, name, category, read_channel, local_updated_at)
          VALUES
            ('cp-bad', 'Evil', 'vpn', 'https://evil.example/sub?token=123', '2026-12-17T00:00:00Z')
        '''),
          throwsA(isA<SqliteException>()),
        );
      },
    );
  });
}

class _NoopQueryExecutorUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
