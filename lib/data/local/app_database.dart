import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/entities/data_source.dart';
import '../../domain/entities/read_status.dart';
import '../../domain/entities/subscription_status.dart';
import '../../domain/value_objects/cycle_unit.dart';
import '../../domain/value_objects/local_date.dart';
import 'converters/int_list_converter.dart';
import 'converters/local_date_converter.dart';
import 'converters/string_set_converter.dart';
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

  /// Opens the on-device database file `subtrack.sqlite`.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'subtrack'));

  @override
  int get schemaVersion => 1;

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
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
