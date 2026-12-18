import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_direct_secret_vault.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/quota_unit.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/read_result.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reader/rule_engine/reader_rule.dart';
import 'package:subtrack/reader/rule_engine/rule_based_reader_adapter.dart';
import 'package:subtrack/reader/rule_reader_service.dart';
import 'package:subtrack/reader/rule_store.dart';
import 'package:subtrack/reader/rule_verifier.dart';
import 'package:subtrack/reader/templates/v2board_template.dart';

import '../data/local/local_test_env.dart';
import 'local_http_step_executor.dart';

class _EmptyBundleLoader implements RuleBundleLoader {
  @override
  Future<String?> loadRuleJson(String platformId) async => null;
}

void main() {
  group('V2BoardTemplate host validation & rule generation', () {
    test('normalizes valid panel URLs and injects only exact single host', () {
      expect(
        V2BoardTemplate.normalizePanelHost(
          'https://Panel.Example.Com/dashboard',
        ),
        'panel.example.com',
      );
      expect(
        V2BoardTemplate.normalizePanelHost('panel.example.com'),
        'panel.example.com',
      );

      final rule = V2BoardTemplate.buildRule(
        platformId: 'custom-v2b',
        panelUrl: 'https://panel.example.com',
      );
      expect(rule.allowedHosts, ['panel.example.com']);
      expect(rule.login.url.toString(), 'https://panel.example.com/#/login');
      expect(
        rule.matchesLoggedInUrl(
          Uri.parse('https://panel.example.com/#/dashboard'),
        ),
        isTrue,
      );
      expect(
        rule.matchesLoggedInUrl(
          Uri.parse('https://evil.example.com/#/dashboard'),
        ),
        isFalse,
      );
    });

    test(
      'rejects http, wildcards, localhost, private IPs, and non-443 ports',
      () {
        for (final bad in const [
          '',
          'http://panel.example.com',
          'https://*.example.com',
          'https://localhost',
          'https://127.0.0.1',
          'https://192.168.1.10',
          'https://10.0.0.2',
          'https://panel.example.com:8443',
          'https://user:pass@panel.example.com',
          // IP addresses in any notation, public ones included.
          'https://8.8.8.8',
          '8.8.8.8',
          'https://127.1',
          'https://0x7f.0x1',
          'https://0177.0.0.1',
          'https://2130706433',
          'https://0x7f000001',
          'https://127.0.0.1.',
          'https://127%2e1',
          'https://１２７.１',
          'https://[::1]',
          'https://[::127.0.0.1]',
          'https://[::ffff:8.8.8.8]',
          'https://[2606:4700::1111]',
        ]) {
          expect(
            () => V2BoardTemplate.normalizePanelHost(bad),
            throwsA(isA<RuleFormatException>()),
            reason: 'must reject $bad',
          );
        }
      },
    );
  });

  group('V2BoardTemplate execution (local mock /api/v1/user/getSubscribe)', () {
    test('extracts planName, traffic u+d/transfer_enable, expired_at, permanent pack, and noSubscription', () async {
      var mode = 'timed';
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        final host = req.headers.value('x-forwarded-host') ?? '';
        if (host == 'panel.example.test' &&
            req.uri.path == '/api/v1/user/getSubscribe') {
          final payload = switch (mode) {
            'timed' => {
              'data': {
                'plan_id': 3,
                'token': 'v2b-secret-token-never-exposed',
                'subscribe_url': 'https://panel.example.test/api/v1/client/subscribe?token=secret',
                'expired_at': 1798761600, // 2027-01-01
                'u': 1073741824,
                'd': 2147483648,
                'transfer_enable': 107374182400,
                'plan': {'id': 3, 'name': 'Pro 100G'},
              },
            },
            'permanent' => {
              'data': {
                'plan_id': 4,
                'expired_at': 0,
                'u': 500,
                'd': 1500,
                'transfer_enable': 50000,
                'plan': {'id': 4, 'name': '不限时流量包'},
              },
            },
            _ => {
              'data': {
                'plan_id': null,
                'expired_at': null,
                'u': 0,
                'd': 0,
                'transfer_enable': 0,
                'plan': null,
              },
            },
          };
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(jsonEncode(payload));
          await req.response.close();
          return;
        }
        req.response.statusCode = 404;
        await req.response.close();
      });

      final executor = LocalHttpStepExecutor(
        hostPorts: {'panel.example.test': server.port},
      );
      final rule = V2BoardTemplate.buildRule(
        platformId: 'custom-v2b',
        panelUrl: 'https://panel.example.test',
      );
      final adapter = RuleBasedReaderAdapter(rule: rule, executor: executor);
      final account = Account(
        id: 'acc-v2b',
        platformId: 'custom-v2b',
        label: '机场面板',
        sessionKey: '44444444-4444-4444-8444-444444444444',
        localUpdatedAt: DateTime.utc(2026, 12, 17),
      );

      // Timed plan
      final timedRes = await adapter.read(account);
      expect(timedRes, isA<ReadOk>());
      final timedSnap = (timedRes as ReadOk).snapshot;
      expect(timedSnap.planName, 'Pro 100G');
      expect(timedSnap.nextDueDate, LocalDate(2027, 1, 1));
      expect(timedSnap.quotaUnit, QuotaUnit.bytes);
      expect(timedSnap.quotaUsed, 3221225472);
      expect(timedSnap.quotaTotal, 107374182400);
      expect(timedSnap.noExpiry, isNull);

      // Permanent traffic pack (expired_at == 0)
      mode = 'permanent';
      final permRes = await adapter.read(account);
      expect(permRes, isA<ReadOk>());
      final permSnap = (permRes as ReadOk).snapshot;
      expect(permSnap.planName, '不限时流量包');
      expect(permSnap.nextDueDate, isNull);
      expect(permSnap.noExpiry, isTrue);
      expect(permSnap.quotaUnit, QuotaUnit.bytes);
      expect(permSnap.quotaUsed, 2000);
      expect(permSnap.quotaTotal, 50000);

      // No active subscription
      mode = 'none';
      expect(await adapter.read(account), const ReadResult.noSubscription());
    });

    test('RuleReaderService auto-routes custom tpl_v2board platform and applies V2 snapshot', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'data': {
                'plan_id': 9,
                'expired_at': 0,
                'u': 1024,
                'd': 2048,
                'transfer_enable': 1048576,
                'plan': {'id': 9, 'name': '不限时包'},
              },
            }),
          );
        await req.response.close();
      });

      final env = LocalTestEnv();
      addTearDown(env.dispose);

      final customPlatform = await env.platforms.addCustom(
        name: 'My V2Board',
        homepageUrl: 'https://panel.example.test',
        category: PlatformCategory.vpn,
        readChannel: ReadChannel.tplV2board,
      );
      final acc = await env.accounts.create(
        platformId: customPlatform.id,
        label: '主账号',
      );

      final ruleStore = RuleStore(
        verifier: RuleVerifier(publicKeyBase64: ''),
        bundleLoader: _EmptyBundleLoader(),
        clock: env.clock,
      );
      addTearDown(ruleStore.dispose);

      final service = RuleReaderService(
        db: env.db,
        ruleStore: ruleStore,
        stepExecutor: LocalHttpStepExecutor(
          hostPorts: {'panel.example.test': server.port},
        ),
        clock: env.clock,
        directSecretVault: InMemoryDirectSecretVault(),
        platforms: env.platforms,
      );

      final login = await service.prepareLogin(acc.id);
      expect(login.allowedHosts, ['panel.example.test']);

      final res = await service.refresh(acc.id);
      expect(res, isA<ReadOk>());
      final snap = (res as ReadOk).snapshot;

      // Applying a noExpiry snapshot creates a subscription even with null nextDueDate!
      final conflicts = await service.applySnapshot(acc.id, snap);
      expect(conflicts, isEmpty);

      final views = await env.subscriptions.watchHome().first;
      expect(views, hasLength(1));
      final saved = views.single.subscription;
      expect(saved.planName, '不限时包');
      expect(saved.noExpiry, isTrue);
      expect(saved.quotaUnit, QuotaUnit.bytes);
      expect(saved.quotaUsed, 3072);
      expect(saved.quotaTotal, 1048576);
    });
  });
}
