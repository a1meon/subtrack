import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/read_result.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reader/rule_engine/reader_rule.dart';
import 'package:subtrack/reader/rule_engine/rule_based_reader_adapter.dart';
import 'package:subtrack/reader/rule_verifier.dart';

import '../../tool/ed25519_signer.dart';
import 'local_http_step_executor.dart';
import 'test_keys.dart';

Account _account(String platformId) => Account(
  id: 'acc-$platformId',
  platformId: platformId,
  label: 'Test $platformId',
  sessionKey: '22222222-2222-4222-8222-222222222222',
  localUpdatedAt: DateTime.utc(2026, 12, 17),
);

void main() {
  group('Bundled draft rules (ChatGPT, Claude, RunningHub)', () {
    for (final platformId in const ['chatgpt', 'claude', 'runninghub']) {
      test(
        '$platformId draft parses, declares unverifiedFields, and signs/verifies',
        () {
          final raw = File('rules/$platformId.json').readAsStringSync();
          final rule = ReaderRule.parseJsonString(raw);
          expect(rule.schema, 1);
          expect(rule.platformId, platformId);
          expect(rule.version, greaterThanOrEqualTo(1));
          expect(rule.isCompatibleWithApp('1.0.0'), isTrue);
          expect(rule.allowedHosts, isNotEmpty);
          expect(rule.steps, isNotEmpty);
          expect(rule.output.noSubscriptionWhen, isNotNull);
          expect(rule.unverifiedFields, isNotEmpty);

          // Verify signing/verification round-trip with test-only keypair.
          final decoded = jsonDecode(raw) as Map<String, Object?>;
          final signed = signRuleDocument(decoded, testRulePrivateSeed);
          final verifier = RuleVerifier(
            publicKeyBase64: testRulePublicKeyBase64,
          );
          expect(
            verifier.verifyJsonObject(signed, label: platformId).isValid,
            isTrue,
          );
        },
      );
    }

    test('executes all three draft rules against local static HTTP fixtures (no external network)', () async {
      var freeMode = false;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        final host = req.headers.value('x-forwarded-host') ?? '';
        final path = req.uri.path;

        // Mock ChatGPT endpoints locally.
        if (host == 'chatgpt.com' && path == '/api/auth/session') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'accessToken': 'mock-cgpt-secret-tok'}));
          await req.response.close();
          return;
        }
        if (host == 'chatgpt.com' &&
            path == '/backend-api/accounts/check/v4-2023-04-27') {
          final auth = req.headers.value(HttpHeaders.authorizationHeader);
          if (auth != 'Bearer mock-cgpt-secret-tok') {
            req.response.statusCode = 401;
            await req.response.close();
            return;
          }
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'accounts': {
                  'default': {
                    'entitlement': freeMode
                        ? {
                            'subscription_plan': 'chatgptfreeplan',
                            'has_active_subscription': false,
                            'expires_at': null,
                            'will_renew': false,
                          }
                        : {
                            'subscription_plan': 'chatgptplusplan',
                            'has_active_subscription': true,
                            'expires_at': '2027-01-20T00:00:00Z',
                            'will_renew': true,
                          },
                  },
                },
              }),
            );
          await req.response.close();
          return;
        }

        // Mock Claude endpoints locally.
        if (host == 'claude.ai' && path == '/api/organizations') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode([
                {
                  'uuid': 'org-123',
                  'billing_type': freeMode ? 'free' : 'stripe_subscription',
                  'rate_limit_tier': freeMode ? 'default' : 'claude_pro',
                },
              ]),
            );
          await req.response.close();
          return;
        }
        if (host == 'claude.ai' &&
            path == '/api/organizations/org-123/subscription_details') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode(
                freeMode
                    ? {'status': 'none'}
                    : {
                        'status': 'active',
                        'plan': 'claude_pro',
                        'current_period_end': '2027-02-01T00:00:00Z',
                        'cancel_at_period_end': false,
                        'amount': 2000,
                        'currency': 'USD',
                      },
              ),
            );
          await req.response.close();
          return;
        }

        // Mock RunningHub static HTML page locally.
        if (host == 'www.runninghub.cn' && path == '/user/vip') {
          final html = freeMode
              ? '''
                <!doctype html>
                <html><body>
                  <main>
                    <div class="vip-info">
                      <span class="vip-plan-name">未开通</span>
                    </div>
                  </main>
                </body></html>
              '''
              : '''
                <!doctype html>
                <html><body>
                  <main>
                    <div class="vip-info">
                      <span class="vip-plan-name">基础版会员</span>
                      <span class="vip-expire-date">到期日：2027年1月25日</span>
                      <span class="vip-auto-renew">已开启自动续费</span>
                      <span class="vip-price">¥39.00/月</span>
                    </div>
                  </main>
                </body></html>
              ''';
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.html
            ..write(html);
          await req.response.close();
          return;
        }

        req.response.statusCode = 404;
        await req.response.close();
      });

      final executor = LocalHttpStepExecutor(
        hostPorts: {
          'chatgpt.com': server.port,
          'claude.ai': server.port,
          'www.runninghub.cn': server.port,
        },
      );

      final chatgpt = RuleBasedReaderAdapter(
        rule: ReaderRule.parseJsonString(
          File('rules/chatgpt.json').readAsStringSync(),
        ),
        executor: executor,
      );
      final claude = RuleBasedReaderAdapter(
        rule: ReaderRule.parseJsonString(
          File('rules/claude.json').readAsStringSync(),
        ),
        executor: executor,
      );
      final runninghub = RuleBasedReaderAdapter(
        rule: ReaderRule.parseJsonString(
          File('rules/runninghub.json').readAsStringSync(),
        ),
        executor: executor,
      );

      // Paid mode: all 3 produce accurate SubscriptionSnapshots.
      final cgptPaid = await chatgpt.read(_account('chatgpt'));
      expect(cgptPaid, isA<ReadOk>());
      final cgptSnap = (cgptPaid as ReadOk).snapshot;
      expect(cgptSnap.planName, 'Plus');
      expect(cgptSnap.nextDueDate, LocalDate(2027, 1, 20));
      expect(cgptSnap.autoRenew, isTrue);
      expect(cgptSnap.priceMinor, isNull);
      expect(cgptSnap.currency, isNull);

      final claudePaid = await claude.read(_account('claude'));
      expect(claudePaid, isA<ReadOk>());
      final claudeSnap = (claudePaid as ReadOk).snapshot;
      expect(claudeSnap.planName, 'Pro');
      expect(claudeSnap.nextDueDate, LocalDate(2027, 2, 1));
      expect(claudeSnap.autoRenew, isTrue);
      expect(claudeSnap.priceMinor, 2000);
      expect(claudeSnap.currency, 'USD');

      final rhPaid = await runninghub.read(_account('runninghub'));
      expect(rhPaid, isA<ReadOk>());
      final rhSnap = (rhPaid as ReadOk).snapshot;
      expect(rhSnap.planName, '基础版会员');
      expect(rhSnap.nextDueDate, LocalDate(2027, 1, 25));
      expect(rhSnap.autoRenew, isTrue);
      expect(rhSnap.priceMinor, 3900);
      expect(rhSnap.currency, 'CNY');

      // Free mode: all 3 yield ReadNoSubscription via output.noSubscriptionWhen.
      freeMode = true;
      expect(
        await chatgpt.read(_account('chatgpt')),
        const ReadResult.noSubscription(),
      );
      expect(
        await claude.read(_account('claude')),
        const ReadResult.noSubscription(),
      );
      expect(
        await runninghub.read(_account('runninghub')),
        const ReadResult.noSubscription(),
      );
    });
  });
}
