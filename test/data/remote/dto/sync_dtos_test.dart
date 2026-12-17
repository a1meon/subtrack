import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/remote/dto/account_dto.dart';
import 'package:subtrack/data/remote/dto/custom_platform_dto.dart';
import 'package:subtrack/data/remote/dto/subscription_dto.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

void main() {
  const forbiddenKeys = {
    'session_key',
    'sessionKey',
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

  group('CustomPlatformDto', () {
    test('round-trips whitelisted fields and excludes local-only columns', () {
      final localTime = DateTime.utc(2026, 12, 17, 8, 0, 0);
      final serverTime = DateTime.utc(2026, 12, 17, 9, 1, 2, 345, 678);
      final deletedTime = DateTime.utc(2026, 12, 17, 9, 0, 0);
      final row = CustomPlatformRow(
        id: 'plat-1',
        userId: 'user-1',
        name: 'Notion',
        monogram: 'N',
        iconEmoji: '📝',
        homepageUrl: 'https://notion.so',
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
        'deleted_at',
      });
      for (final key in forbiddenKeys) {
        expect(json.containsKey(key), isFalse, reason: 'must exclude $key');
      }
      expect(json['name'], 'Notion');
      expect(json['icon_emoji'], '📝');
      expect(json['deleted_at'], deletedTime.toIso8601String());

      final pulled = CustomPlatformDto.fromRemoteJson({
        ...json,
        'updated_at': serverTime.toIso8601String(),
      });
      expect(pulled.id, 'plat-1');
      expect(pulled.serverUpdatedAt, serverTime);
      expect(pulled.deletedAt, deletedTime);

      final companion = pulled.toLocalCompanion(
        syncedAt: DateTime.utc(2026, 12, 17, 10),
        existingLocalIconPath: '/local/only/icon.png',
      );
      expect(companion.localIconPath.value, '/local/only/icon.png');
      expect(companion.serverUpdatedAt.value, serverTime);
      expect(companion.localUpdatedAt.value, serverTime);
      expect(companion.dirty.value, isFalse);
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

  group('SubscriptionDto', () {
    test('round-trips full subscription including reminderOffsets and excludes local fields', () {
      final serverTime = DateTime.utc(2026, 12, 17, 9, 30, 0, 111, 222);
      final row = SubscriptionRow(
        id: 'sub-1',
        userId: 'user-1',
        accountId: 'acc-1',
        planName: 'Plus',
        priceMinor: 2000,
        currency: 'USD',
        cycleUnit: CycleUnit.month,
        cycleCount: 1,
        anchorDate: LocalDate(2026, 1, 31),
        nextDueDate: LocalDate(2027, 1, 31),
        autoRenew: true,
        status: SubscriptionStatus.active,
        source: DataSource.webReader,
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
      expect(json['source'], 'webReader');

      final pulled = SubscriptionDto.fromRemoteJson({
        ...json,
        'updated_at': serverTime.toIso8601String(),
      });
      expect(pulled.serverUpdatedAt, serverTime);
      expect(pulled.reminderOffsets, [7, 3, 1, 0]);
      expect(pulled.manualFields, {'nextDueDate', 'planName'});
      expect(pulled.anchorDate, LocalDate(2026, 1, 31));
      expect(pulled.nextDueDate, LocalDate(2027, 1, 31));
    });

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
    });

    test('rejects half-known price from remote JSON', () {
      expect(
        () => SubscriptionDto.fromRemoteJson({
          'id': 'sub-bad',
          'user_id': 'user-1',
          'account_id': 'acc-1',
          'plan_name': 'Pro',
          'price_minor': 1000,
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
        }),
        throwsFormatException,
      );
    });
  });
}
