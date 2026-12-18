import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_direct_secret_vault.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/quota_unit.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/read_result.dart';
import 'package:subtrack/reader/direct/deepseek_balance_reader_adapter.dart';

Account _deepseekAccount([String id = 'acc-ds']) => Account(
  id: id,
  platformId: 'deepseek',
  label: 'DeepSeek 主号',
  sessionKey: '33333333-3333-4333-8333-333333333333',
  localUpdatedAt: DateTime.utc(2026, 12, 17),
);

void main() {
  group('DeepSeekBalanceInfo parser', () {
    test('parses CNY/USD balances with exact integer minor units and clamps negatives', () {
      final cny = DeepSeekBalanceInfo.tryParseJson(
        jsonEncode({
          'is_available': true,
          'balance_infos': [
            {
              'currency': 'USD',
              'total_balance': '10.00',
              'granted_balance': '0.00',
              'topped_up_balance': '10.00',
            },
            {
              'currency': 'CNY',
              'total_balance': '123.456',
              'granted_balance': '10.00',
              'topped_up_balance': '113.456',
            },
          ],
        }),
      );
      expect(cny, isNotNull);
      expect(cny!.isAvailable, isTrue);
      expect(cny.currency, 'CNY');
      expect(cny.totalBalanceMinor, 12346); // Half-up rounding on .456

      final overdraft = DeepSeekBalanceInfo.tryParseJson(
        jsonEncode({
          'is_available': false,
          'balance_infos': [
            {
              'currency': 'USD',
              'total_balance': '-2.50',
              'granted_balance': '0.00',
              'topped_up_balance': '-2.50',
            },
          ],
        }),
      );
      expect(overdraft, isNotNull);
      expect(overdraft!.isAvailable, isFalse);
      expect(overdraft.currency, 'USD');
      expect(overdraft.totalBalanceMinor, 0);
    });

    test('returns null on malformed payload or empty balance_infos', () {
      expect(DeepSeekBalanceInfo.tryParseJson('not json'), isNull);
      expect(
        DeepSeekBalanceInfo.tryParseJson(
          jsonEncode({'is_available': true, 'balance_infos': <Object?>[]}),
        ),
        isNull,
      );
    });
  });

  group('DeepSeekBalanceReaderAdapter (local mock HTTP)', () {
    test('returns needsLogin when API key is not configured', () async {
      final vault = InMemoryDirectSecretVault();
      final adapter = DeepSeekBalanceReaderAdapter(secretVault: vault);
      expect(
        await adapter.read(_deepseekAccount()),
        const ReadResult.needsLogin(),
      );
    });

    test('reads balance with Bearer token and maps to V2 quota balanceMinor snapshot', () async {
      String? receivedAuth;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        receivedAuth = req.headers.value(HttpHeaders.authorizationHeader);
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'is_available': true,
              'balance_infos': [
                {
                  'currency': 'CNY',
                  'total_balance': '88.50',
                  'granted_balance': '8.50',
                  'topped_up_balance': '80.00',
                },
              ],
            }),
          );
        await req.response.close();
      });

      final vault = InMemoryDirectSecretVault();
      const apiKey = 'sk-deepseek-test-secret-0123456789abcdef';
      await vault.writeSecret(
        accountId: 'acc-ds',
        channel: ReadChannel.apiKey.wireValue,
        secret: apiKey,
      );

      final adapter = DeepSeekBalanceReaderAdapter(
        secretVault: vault,
        endpoint: Uri.parse('http://127.0.0.1:${server.port}/user/balance'),
      );
      final result = await adapter.read(_deepseekAccount());
      expect(receivedAuth, 'Bearer $apiKey');
      expect(result, isA<ReadOk>());
      final snap = (result as ReadOk).snapshot;
      expect(snap.source, DataSource.apiKey);
      expect(snap.noExpiry, isTrue);
      expect(snap.nextDueDate, isNull);
      expect(snap.priceMinor, isNull);
      expect(snap.currency, isNull);
      expect(snap.quotaUnit, QuotaUnit.balanceMinor);
      expect(snap.quotaUsed, isNull);
      expect(snap.quotaTotal, 8850);
      expect(snap.quotaCurrency, 'CNY');
    });

    test('classifies 401 unauthorized, 429 rate-limit, and network error without leaking API key', () async {
      var mode = 401;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        req.response
          ..statusCode = mode
          ..write('{"error":"failed for key"}');
        await req.response.close();
      });

      final vault = InMemoryDirectSecretVault();
      const apiKey = 'sk-VERYSECRETKEYPREFIX999999SUFFIX';
      await vault.writeSecret(
        accountId: 'acc-ds',
        channel: ReadChannel.apiKey.wireValue,
        secret: apiKey,
      );

      final adapter = DeepSeekBalanceReaderAdapter(
        secretVault: vault,
        endpoint: Uri.parse('http://127.0.0.1:${server.port}/user/balance'),
      );

      // 401 Unauthorized
      final r401 = await adapter.read(_deepseekAccount());
      expect(r401, isA<ReadRuleError>());
      final e401 = r401 as ReadRuleError;
      expect(e401.stepId, DeepSeekErrorKind.unauthorized.code);
      expect(e401.message, isNot(contains('VERYSECRET')));
      expect(e401.message, isNot(contains('SUFFIX')));
      expect(e401.message, isNot(contains('sk-')));

      // 429 Too Many Requests
      mode = 429;
      final r429 = await adapter.read(_deepseekAccount());
      expect(r429, isA<ReadRuleError>());
      final e429 = r429 as ReadRuleError;
      expect(e429.stepId, DeepSeekErrorKind.rateLimited.code);
      expect(e429.message, isNot(contains('sk-')));

      // Network error (closed server)
      await server.close(force: true);
      final rNet = await adapter.read(_deepseekAccount());
      expect(rNet, isA<ReadRuleError>());
      final eNet = rNet as ReadRuleError;
      expect(eNet.stepId, DeepSeekErrorKind.network.code);
      expect(eNet.message, isNot(contains('sk-')));
    });

    test('logout deletes API key from DirectSecretVault', () async {
      final vault = InMemoryDirectSecretVault();
      await vault.writeSecret(
        accountId: 'acc-ds',
        channel: ReadChannel.apiKey.wireValue,
        secret: 'sk-to-delete',
      );
      final adapter = DeepSeekBalanceReaderAdapter(secretVault: vault);
      await adapter.logout(_deepseekAccount());
      expect(
        await vault.readSecret(
          accountId: 'acc-ds',
          channel: ReadChannel.apiKey.wireValue,
        ),
        isNull,
      );
    });
  });
}
