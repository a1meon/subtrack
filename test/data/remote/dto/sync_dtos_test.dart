import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/remote/dto/account_dto.dart';
import 'package:subtrack/data/remote/dto/custom_platform_dto.dart';
import 'package:subtrack/data/remote/dto/subscription_dto.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/quota_unit.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

void main() {
  // Mirrors `forbidden_columns` in supabase/migrations/0002_verify_v2_schema.sql
  // plus camelCase variants and server-managed timestamps.
  const forbiddenKeys = {
    'session_key',
    'sessionKey',
    'password',
    'passwd',
    'cookie',
    'cookies',
    'token',
    'access_token',
    'refresh_token',
    'auth_token',
    'secret',
    'sub_url',
    'subscribe_url',
    'subscription_url',
    'api_key',
    'apiKey',
    'last_read_at',
    'lastReadAt',
    'read_status',
    'readStatus',
    'local_icon_path',
    'localIconPath',
    'local_updated_at',
    'localUpdatedAt',
    'server_updated_at',
    'serverUpdatedAt',
    'dirty',
    'synced_at',
    'syncedAt',
    'updated_at',
    'created_at',
  };

  group('CustomPlatformDto (V2)', () {
    test('round-trips V2 whitelisted fields (category, read_channel) and excludes local/secret columns', () {
      final localTime = DateTime.utc(2026, 12, 17, 8, 0, 0);
      final serverTime = DateTime.utc(2026, 12, 17, 9, 1, 2, 345, 678);
      final deletedTime = DateTime.utc(2026, 12, 17, 9, 0, 0);
      final row = CustomPlatformRow(
        id: 'plat-1',
        userId: 'user-1',
        name: 'My Airport',
        monogram: 'MA',
        iconEmoji: '✈️',
        homepageUrl: 'https://panel.example.com',
        category: PlatformCategory.vpn,
        readChannel: ReadChannel.tplV2board,
        localIconPath: '/local/only/icon.png',
        localUpdatedAt: localTime,
        serverUpdatedAt: serverTime,
        deletedAt: deletedTime,
        dirty: true,
        syncedAt: localTime,
      );

      final dto = CustomPlatformDto.fromRow(row, userId: 'user-1');
      final json = dto.toRemoteJson();

      expect(json.keys.toSet(), {
        'id',
        'user_id',
        'name',
        'monogram',
        'icon_emoji',
        'homepage_url',
        'category',
        'read_channel',
        'deleted_at',
      });
      for (final key in forbiddenKeys) {
        expect(json.containsKey(key), isFalse, reason: 'must exclude $key');
      }
      expect(json['name'], 'My Airport');
      expect(json['icon_emoji'], '✈️');
      expect(json['category'], 'vpn');
      expect(json['read_channel'], 'tpl_v2board');
      expect(json['deleted_at'], deletedTime.toIso8601String());

      final pulled = CustomPlatformDto.fromRemoteJson({
        ...json,
        'updated_at': serverTime.toIso8601String(),
      });
      expect(pulled.id, 'plat-1');
      expect(pulled.category, PlatformCategory.vpn);
      expect(pulled.readChannel, ReadChannel.tplV2board);
      expect(pulled.serverUpdatedAt, serverTime);
      expect(pulled.deletedAt, deletedTime);

      final companion = pulled.toLocalCompanion(
        syncedAt: DateTime.utc(2026, 12, 17, 10),
        existingLocalIconPath: '/local/only/icon.png',
      );
      expect(companion.category.value, PlatformCategory.vpn);
      expect(companion.readChannel.value, ReadChannel.tplV2board);
      expect(companion.localIconPath.value, '/local/only/icon.png');
      expect(companion.serverUpdatedAt.value, serverTime);
      expect(companion.localUpdatedAt.value, serverTime);
      expect(companion.dirty.value, isFalse);
    });

    test('normalizes legacy category values and defaults missing category to other', () {
      final serverTime = DateTime.utc(2026, 12, 17, 9);
      final fromLegacyAi = CustomPlatformDto.fromRemoteJson({
        'id': 'p-ai',
        'user_id': 'u-1',
        'name': 'Custom AI',
        'category': 'ai',
        'read_channel': 'api_key',
        'updated_at': serverTime.toIso8601String(),
      });
      expect(fromLegacyAi.category, PlatformCategory.aiTools);
      expect(fromLegacyAi.toRemoteJson()['category'], 'ai_tools');
      expect(fromLegacyAi.readChannel, ReadChannel.apiKey);

      final fromLegacyStorage = CustomPlatformDto.fromRemoteJson({
        'id': 'p-store',
        'user_id': 'u-1',
        'name': 'Drive',
        'category': 'storage',
        'read_channel': null,
        'updated_at': serverTime.toIso8601String(),
      });
      expect(fromLegacyStorage.category, PlatformCategory.other);
      expect(fromLegacyStorage.toRemoteJson()['category'], 'other');
      expect(fromLegacyStorage.readChannel, isNull);
    });

    test('rejects unrecognized read_channel values (must never hold URLs or secrets)', () {
      expect(
        () => CustomPlatformDto.fromRemoteJson({
          'id': 'p-bad',
          'user_id': 'u-1',
          'name': 'Bad',
          'category': 'vpn',
          'read_channel': 'https://airport.example.com/sub?token=secret',
          'updated_at': DateTime.utc(2026, 12, 17).toIso8601String(),
        }),
        throwsFormatException,
      );
    });
  });

  group('AccountDto', () {
    test('round-trips whitelisted fields and strictly excludes session/reader fields', () {
      final localTime = DateTime.utc(2026, 12, 17, 8);
      final serverTime = DateTime.utc(2026, 12, 17, 9, 10, 11, 123, 456);
      final row = AccountRow(
        id: 'acc-1',
        userId: 'user-1',
        platformId: 'chatgpt',
        label: '工作号',
        note: 'team billing',
        sessionKey: 'secret-webview-uuid',
        lastReadAt: DateTime.utc(2026, 12, 16, 12),
        readStatus: ReadStatus.ok,
        localUpdatedAt: localTime,
        serverUpdatedAt: null,
        deletedAt: null,
        dirty: true,
        syncedAt: null,
      );

      final dto = AccountDto.fromRow(row, userId: 'user-1');
      final json = dto.toRemoteJson();

      expect(json.keys.toSet(), {
        'id',
        'user_id',
        'platform_id',
        'label',
        'note',
        'deleted_at',
      });
      for (final key in forbiddenKeys) {
        expect(json.containsKey(key), isFalse, reason: 'must exclude $key');
      }
      expect(json.values, isNot(contains('secret-webview-uuid')));

      final pulled = AccountDto.fromRemoteJson({
        ...json,
        'updated_at': serverTime.toIso8601String(),
      });
      expect(pulled.serverUpdatedAt, serverTime);
      expect(pulled.label, '工作号');
      expect(pulled.note, 'team billing');

      final companion = pulled.toLocalCompanion(
        syncedAt: DateTime.utc(2026, 12, 17, 10),
        sessionKey: 'secret-webview-uuid',
        existingLastReadAt: row.lastReadAt,
        existingReadStatus: ReadStatus.ok,
      );
      expect(companion.sessionKey.value, 'secret-webview-uuid');
      expect(companion.lastReadAt.value, row.lastReadAt);
      expect(companion.readStatus.value, ReadStatus.ok);
      expect(companion.dirty.value, isFalse);
    });
  });

  group('SubscriptionDto (V2)', () {
    test('round-trips full V2 subscription including bundles, noExpiry, and quota 4-tuple', () {
      final serverTime = DateTime.utc(2026, 12, 17, 9, 30, 0, 111, 222);
      final row = SubscriptionRow(
        id: 'sub-1',
        userId: 'user-1',
        accountId: 'acc-1',
        planName: 'Pro 500G',
        priceMinor: 2800,
        currency: 'CNY',
        cycleUnit: CycleUnit.month,
        cycleCount: 1,
        anchorDate: LocalDate(2026, 1, 31),
        nextDueDate: LocalDate(2027, 1, 31),
        autoRenew: true,
        status: SubscriptionStatus.active,
        source: DataSource.subUrl,
        isBundled: false,
        bundledWith: null,
        noExpiry: false,
        quotaUnit: QuotaUnit.bytes,
        quotaUsed: 150 * 1024 * 1024 * 1024,
        quotaTotal: 500 * 1024 * 1024 * 1024,
        quotaCurrency: null,
        manualFields: {'nextDueDate', 'planName'},
        reminderOffsets: const [7, 3, 1, 0],
        note: 'shared workspace',
        localUpdatedAt: DateTime.utc(2026, 12, 17, 8),
        serverUpdatedAt: null,
        deletedAt: null,
        dirty: true,
        syncedAt: null,
      );

      final dto = SubscriptionDto.fromRow(row, userId: 'user-1');
      final json = dto.toRemoteJson();

      expect(json.keys.toSet(), {
        'id',
        'user_id',
        'account_id',
        'plan_name',
        'price_minor',
        'currency',
        'cycle_unit',
        'cycle_count',
        'anchor_date',
        'next_due_date',
        'auto_renew',
        'status',
        'source',
        'is_bundled',
        'bundled_with',
        'no_expiry',
        'quota_unit',
        'quota_used',
        'quota_total',
        'quota_currency',
        'manual_fields',
        'reminder_offsets',
        'note',
        'deleted_at',
      });
      for (final key in forbiddenKeys) {
        expect(json.containsKey(key), isFalse, reason: 'must exclude $key');
      }
      expect(json['anchor_date'], '2026-01-31');
      expect(json['next_due_date'], '2027-01-31');
      expect(json['manual_fields'], ['nextDueDate', 'planName']);
      expect(json['reminder_offsets'], [7, 3, 1, 0]);
      expect(json['source'], 'subUrl');
      expect(json['is_bundled'], isFalse);
      expect(json['no_expiry'], isFalse);
      expect(json['quota_unit'], 'bytes');
      expect(json['quota_used'], 150 * 1024 * 1024 * 1024);
      expect(json['quota_total'], 500 * 1024 * 1024 * 1024);
      expect(json['quota_currency'], isNull);

      final pulled = SubscriptionDto.fromRemoteJson({
        ...json,
        'updated_at': serverTime.toIso8601String(),
      });
      expect(pulled.serverUpdatedAt, serverTime);
      expect(pulled.source, DataSource.subUrl);
      expect(pulled.quotaUnit, QuotaUnit.bytes);
      expect(pulled.quotaUsed, 150 * 1024 * 1024 * 1024);
      expect(pulled.quotaTotal, 500 * 1024 * 1024 * 1024);
      expect(pulled.quotaCurrency, isNull);

      final companion = pulled.toLocalCompanion(
        syncedAt: DateTime.utc(2026, 12, 17, 10),
      );
      expect(companion.quotaUnit.value, QuotaUnit.bytes);
      expect(companion.quotaUsed.value, 150 * 1024 * 1024 * 1024);
      expect(companion.quotaTotal.value, 500 * 1024 * 1024 * 1024);
      expect(companion.dirty.value, isFalse);
    });

    test(
      'round-trips DeepSeek apiKey balance_minor and bundled membership',
      () {
        final serverTime = DateTime.utc(2026, 12, 17, 9);
        final apiKeyRow = SubscriptionRow(
          id: 'sub-ds',
          userId: 'user-1',
          accountId: 'acc-ds',
          planName: 'API 余额',
          priceMinor: null,
          currency: null,
          cycleUnit: CycleUnit.month,
          cycleCount: 1,
          anchorDate: LocalDate(2026, 12, 17),
          nextDueDate: LocalDate(2026, 12, 17),
          autoRenew: false,
          status: SubscriptionStatus.active,
          source: DataSource.apiKey,
          isBundled: false,
          bundledWith: null,
          noExpiry: true,
          quotaUnit: QuotaUnit.balanceMinor,
          quotaUsed: null,
          quotaTotal: 12345,
          quotaCurrency: 'CNY',
          manualFields: const {},
          reminderOffsets: null,
          note: null,
          localUpdatedAt: DateTime.utc(2026, 12, 17, 8),
          serverUpdatedAt: null,
          deletedAt: null,
          dirty: true,
          syncedAt: null,
        );
        final json = SubscriptionDto.fromRow(
          apiKeyRow,
          userId: 'user-1',
        ).toRemoteJson();
        expect(json['source'], 'apiKey');
        expect(json['no_expiry'], isTrue);
        expect(json['quota_unit'], 'balance_minor');
        expect(json['quota_total'], 12345);
        expect(json['quota_currency'], 'CNY');

        final pulled = SubscriptionDto.fromRemoteJson({
          ...json,
          'updated_at': serverTime.toIso8601String(),
        });
        expect(pulled.source, DataSource.apiKey);
        expect(pulled.noExpiry, isTrue);
        expect(pulled.quotaUnit, QuotaUnit.balanceMinor);
        expect(pulled.quotaTotal, 12345);
        expect(pulled.quotaCurrency, 'CNY');

        final bundled = SubscriptionDto.fromRemoteJson({
          ...json,
          'id': 'sub-88vip',
          'source': 'manual',
          'is_bundled': true,
          'bundled_with': '88VIP',
          'no_expiry': false,
          'quota_unit': null,
          'quota_used': null,
          'quota_total': null,
          'quota_currency': null,
          'updated_at': serverTime.toIso8601String(),
        });
        expect(bundled.isBundled, isTrue);
        expect(bundled.bundledWith, '88VIP');
      },
    );

    test('supports unknown price (both priceMinor and currency null) and null reminderOffsets', () {
      final serverTime = DateTime.utc(2026, 12, 17, 9);
      final pulled = SubscriptionDto.fromRemoteJson({
        'id': 'sub-2',
        'user_id': 'user-1',
        'account_id': 'acc-1',
        'plan_name': 'Pro',
        'price_minor': null,
        'currency': null,
        'cycle_unit': 'year',
        'cycle_count': 1,
        'anchor_date': '2026-01-01',
        'next_due_date': '2027-01-01',
        'auto_renew': false,
        'status': 'paused',
        'source': 'manual',
        'manual_fields': <String>[],
        'reminder_offsets': null,
        'note': null,
        'updated_at': serverTime.toIso8601String(),
        'deleted_at': null,
      });
      expect(pulled.priceMinor, isNull);
      expect(pulled.currency, isNull);
      expect(pulled.reminderOffsets, isNull);
      expect(pulled.status, SubscriptionStatus.paused);
      expect(pulled.isBundled, isFalse);
      expect(pulled.noExpiry, isFalse);
      expect(pulled.quotaUnit, isNull);
    });

    test(
      'rejects invalid price pair and invalid quota 4-tuple from remote JSON',
      () {
        Map<String, Object?> baseJson() => {
          'id': 'sub-bad',
          'user_id': 'user-1',
          'account_id': 'acc-1',
          'plan_name': 'Pro',
          'price_minor': null,
          'currency': null,
          'cycle_unit': 'month',
          'cycle_count': 1,
          'anchor_date': '2026-01-01',
          'next_due_date': '2027-01-01',
          'auto_renew': true,
          'status': 'active',
          'source': 'manual',
          'manual_fields': <String>[],
          'reminder_offsets': null,
          'note': null,
          'updated_at': DateTime.utc(2026, 12, 17).toIso8601String(),
          'deleted_at': null,
        };

        // Half-known price.
        expect(
          () => SubscriptionDto.fromRemoteJson({
            ...baseJson(),
            'price_minor': 1000,
            'currency': null,
          }),
          throwsFormatException,
        );
        // balance_minor missing quota_currency.
        expect(
          () => SubscriptionDto.fromRemoteJson({
            ...baseJson(),
            'quota_unit': 'balance_minor',
            'quota_total': 100,
            'quota_currency': null,
          }),
          throwsFormatException,
        );
        // bytes with non-null quota_currency.
        expect(
          () => SubscriptionDto.fromRemoteJson({
            ...baseJson(),
            'quota_unit': 'bytes',
            'quota_total': 100,
            'quota_currency': 'USD',
          }),
          throwsFormatException,
        );
        // quota_total without quota_unit.
        expect(
          () => SubscriptionDto.fromRemoteJson({
            ...baseJson(),
            'quota_unit': null,
            'quota_total': 100,
          }),
          throwsFormatException,
        );
        // Negative quota_used.
        expect(
          () => SubscriptionDto.fromRemoteJson({
            ...baseJson(),
            'quota_unit': 'bytes',
            'quota_used': -1,
          }),
          throwsFormatException,
        );
        // bundled_with > 100 chars.
        expect(
          () => SubscriptionDto.fromRemoteJson({
            ...baseJson(),
            'is_bundled': true,
            'bundled_with': 'a' * 101,
          }),
          throwsFormatException,
        );
      },
    );
  });
}
