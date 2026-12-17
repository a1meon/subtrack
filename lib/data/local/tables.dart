import 'package:drift/drift.dart';

import '../../domain/entities/data_source.dart';
import '../../domain/entities/read_status.dart';
import '../../domain/entities/subscription_status.dart';
import '../../domain/value_objects/cycle_unit.dart';
import 'converters/int_list_converter.dart';
import 'converters/local_date_converter.dart';
import 'converters/string_set_converter.dart';

// drift tables mirroring docs/architecture.md §4, plus local-only columns
// (§3.1, §5). Synced tables share the same bookkeeping columns:
//
// - user_id: null while signed out, backfilled on first sign-in (§3.1).
// - local_updated_at: last local change, set even when offline.
// - server_updated_at: server `updated_at`; only this is used for sync
//   cursors and conflicts (§5). Null until first synced.
// - deleted_at: soft delete; purged locally after 30 days (§5).
// - dirty: local change not pushed yet; synced_at: last successful push.
//
// Column names are snake_case, matching Supabase.

/// User-created platforms (`public.custom_platforms`).
@DataClassName('CustomPlatformRow')
class CustomPlatforms extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get monogram => text().nullable()();
  TextColumn get iconEmoji => text().nullable()();
  TextColumn get homepageUrl => text().nullable()();

  /// Local only, never synced (§3.1).
  TextColumn get localIconPath => text().nullable()();

  DateTimeColumn get localUpdatedAt => dateTime()();
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// `public.accounts` + local-only session columns.
@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get platformId => text()();
  TextColumn get label => text().withLength(min: 1, max: 60)();
  TextColumn get note => text().nullable().withLength(max: 500)();

  /// WKWebsiteDataStore identifier; local only, never synced (§7).
  TextColumn get sessionKey => text()();

  /// Local only.
  DateTimeColumn get lastReadAt => dateTime().nullable()();

  /// Local only.
  TextColumn get readStatus =>
      textEnum<ReadStatus>().withDefault(Constant(ReadStatus.never.name))();

  DateTimeColumn get localUpdatedAt => dateTime()();
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// `public.subscriptions`.
@DataClassName('SubscriptionRow')
class Subscriptions extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get planName => text().withDefault(const Constant(''))();

  /// Minor units; null together with [currency] when unknown.
  IntColumn get priceMinor => integer().nullable()();
  TextColumn get currency => text().nullable().withLength(min: 3, max: 3)();
  TextColumn get cycleUnit => textEnum<CycleUnit>()();
  IntColumn get cycleCount => integer().withDefault(const Constant(1))();
  TextColumn get anchorDate => text().map(const LocalDateConverter())();
  TextColumn get nextDueDate => text().map(const LocalDateConverter())();
  BoolColumn get autoRenew => boolean().withDefault(const Constant(true))();
  TextColumn get status => textEnum<SubscriptionStatus>().withDefault(
    Constant(SubscriptionStatus.active.name),
  )();
  TextColumn get source =>
      textEnum<DataSource>().withDefault(Constant(DataSource.manual.name))();
  TextColumn get manualFields => text()
      .map(const StringSetConverter())
      .withDefault(const Constant('[]'))();

  /// null = device-wide settings.
  TextColumn get reminderOffsets =>
      text().map(const IntListConverter()).nullable()();
  TextColumn get note => text().nullable().withLength(max: 1000)();

  DateTimeColumn get localUpdatedAt => dateTime()();
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK ((price_minor IS NULL) = (currency IS NULL))',
    'CHECK (price_minor IS NULL OR price_minor >= 0)',
    'CHECK (cycle_count BETWEEN 1 AND 120)',
  ];
}

/// Device-level key/value settings, never synced (reminder settings, §8).
@DataClassName('DeviceSettingRow')
class DeviceSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
