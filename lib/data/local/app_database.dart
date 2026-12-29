import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../app/env.dart';
import '../../domain/entities/data_source.dart';
import '../../domain/entities/platform_category.dart';
import '../../domain/entities/quota_unit.dart';
import '../../domain/entities/read_channel.dart';
import '../../domain/entities/read_status.dart';
import '../../domain/entities/subscription_status.dart';
import '../../domain/value_objects/cycle_unit.dart';
import '../../domain/value_objects/local_date.dart';
import 'converters/int_list_converter.dart';
import 'converters/local_date_converter.dart';
import 'converters/platform_category_converter.dart';
import 'converters/quota_unit_converter.dart';
import 'converters/read_channel_converter.dart';
import 'converters/string_set_converter.dart';
import 'mac_storage.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Local SQLite database (drift), the app's source of truth (§1, §5).
///
/// DateTime columns are stored as ISO-8601 text (see `build.yaml`) so the
/// microsecond precision of the server `updated_at` survives a round trip.
@DriftDatabase(
  tables: [CustomPlatforms, Accounts, Subscriptions, DeviceSettings],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The separate Mac installation must never resolve the default file.
  factory AppDatabase.open() {
    if (AppEnv.localTrial) {
      throw StateError('Default database disabled in local trial');
    }
    if (AppEnv.standaloneMac) {
      return AppDatabase(openMacStorage());
    }
    return AppDatabase(driftDatabase(name: 'subtrack'));
  }

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      // Same rule as the remote `accounts_label_unique` index (§4); one user
      // per device, so user_id is not part of the key.
      await customStatement(
        'CREATE UNIQUE INDEX accounts_label_unique '
        'ON accounts (platform_id, label) WHERE deleted_at IS NULL',
      );
      await customStatement(
        'CREATE INDEX subscriptions_next_due '
        'ON subscriptions (next_due_date) WHERE deleted_at IS NULL',
      );
      await customStatement(
        'CREATE INDEX subscriptions_account ON subscriptions (account_id)',
      );
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Lossless V1 -> V2 incremental migration matching
        // supabase/migrations/0002_v2_categories_quota_and_bundles.sql.
        await m.addColumn(customPlatforms, customPlatforms.category);
        await m.addColumn(customPlatforms, customPlatforms.readChannel);
        await m.addColumn(subscriptions, subscriptions.isBundled);
        await m.addColumn(subscriptions, subscriptions.bundledWith);
        await m.addColumn(subscriptions, subscriptions.noExpiry);
        await m.addColumn(subscriptions, subscriptions.quotaUnit);
        await m.addColumn(subscriptions, subscriptions.quotaUsed);
        await m.addColumn(subscriptions, subscriptions.quotaTotal);
        await m.addColumn(subscriptions, subscriptions.quotaCurrency);
      }
      if (from == 2) {
        // Fresh V2 databases had a five-value CHECK. Databases upgraded
        // from V1 only added a plain TEXT column and need no rewrite.
        final table = await customSelect(
          "SELECT sql FROM sqlite_master WHERE type='table' AND name='custom_platforms'",
        ).getSingle();
        if (table.read<String>('sql').contains('category IN')) {
          // Drift copies every column by name inside a transaction, including
          // tombstones, sync metadata and local-only icon paths.
          await m.alterTable(TableMigration(customPlatforms));
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
