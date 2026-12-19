import 'package:drift/drift.dart';

import '../../domain/entities/data_source.dart';
import '../../domain/entities/read_status.dart';
import '../../domain/entities/subscription_status.dart';
import '../../domain/value_objects/cycle_unit.dart';
import 'converters/int_list_converter.dart';
import 'converters/local_date_converter.dart';
import 'converters/platform_category_converter.dart';
import 'converters/quota_unit_converter.dart';
import 'converters/read_channel_converter.dart';
import 'converters/string_set_converter.dart';

// drift tables mirroring docs/architecture.md §4 (v1 + 0002 V2 schema), plus
// local-only columns (§3.1, §5). Synced tables share the same bookkeeping
// columns:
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

  /// Local category, including extended values unsupported by V2 remote.
  TextColumn get category => text()
      .map(const PlatformCategoryConverter())
      .withDefault(const Constant('other'))();

  /// V2 optional read channel type enum (`sub_url` | `tpl_v2board` |
  /// `tpl_sspanel` | `api_key`). NEVER stores URLs, API keys, or secrets.
  TextColumn get readChannel =>
      text().map(const ReadChannelConverter()).nullable()();

  /// Local only, never synced (§3.1).
  TextColumn get localIconPath => text().nullable()();

  DateTimeColumn get localUpdatedAt => dateTime()();
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (category IN ('ai_tools', 'video', 'music', 'vpn', 'design', "
        "'development', 'cloud_storage', 'productivity', 'membership', 'security', 'other'))",
    "CHECK (read_channel IS NULL OR read_channel IN ('sub_url', 'tpl_v2board', 'tpl_sspanel', 'api_key'))",
  ];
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

/// `public.subscriptions` (v1 + 0002 V2 columns).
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

  /// V2: bundled/perk membership excluded from monthly spend totals (§3.2).
  BoolColumn get isBundled => boolean().withDefault(const Constant(false))();

  /// V2: optional parent bundle label (max 100 chars, e.g. "88VIP").
  TextColumn get bundledWith => text().nullable().withLength(max: 100)();

  /// V2: permanent / no-expiry plan (e.g. VPN expire=0 or prepaid balance).
  BoolColumn get noExpiry => boolean().withDefault(const Constant(false))();

  /// V2: integer quota 4-tuple (`bytes` | `balance_minor` | `credits`).
  TextColumn get quotaUnit =>
      text().map(const QuotaUnitConverter()).nullable()();
  IntColumn get quotaUsed => integer().nullable()();
  IntColumn get quotaTotal => integer().nullable()();
  TextColumn get quotaCurrency =>
      text().nullable().withLength(min: 3, max: 3)();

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
    "CHECK (source IN ('manual', 'webReader', 'subUrl', 'apiKey', 'email'))",
    'CHECK (bundled_with IS NULL OR length(bundled_with) <= 100)',
    "CHECK (quota_unit IS NULL OR quota_unit IN ('bytes', 'balance_minor', 'credits'))",
    'CHECK (quota_used IS NULL OR quota_used >= 0)',
    'CHECK (quota_total IS NULL OR quota_total >= 0)',
    "CHECK ((coalesce(quota_unit, '') = 'balance_minor') = (quota_currency IS NOT NULL))",
    'CHECK (quota_unit IS NOT NULL OR (quota_used IS NULL AND quota_total IS NULL))',
  ];
}

/// Device-level key/value settings, never synced (appearance, reminder
/// settings, rule cache, §3.1, §8, §13).
@DataClassName('DeviceSettingRow')
class DeviceSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
