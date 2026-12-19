import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/read_result.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reader/rule_engine/reader_rule.dart';
import 'package:subtrack/reader/rule_engine/rule_based_reader_adapter.dart';
import 'package:subtrack/reader/rule_store.dart';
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
  const allBundledPlatforms = [
    'chatgpt',
    'claude',
    'runninghub',
    'cursor',
    'midjourney',
    'perplexity',
    'netflix',
    'bilibili',
    'spotify',
  ];

  group('All 9 bundled P0 rules (V1 + 6 V2 rules)', () {
    test(
      'RuleStore.defaultBundledPlatformIds lists all 9 built-in platforms',
      () {
        expect(
          RuleStore.defaultBundledPlatformIds.toSet(),
          allBundledPlatforms.toSet(),
        );
      },
    );

    for (final platformId in allBundledPlatforms) {
      test(
        '$platformId draft parses, enforces security invariants, declares unverifiedFields, and signs/verifies',
        () {
          final raw = File('rules/$platformId.json').readAsStringSync();
          final rule = ReaderRule.parseJsonString(raw);
          final entry = rule.login.url;
          expect(rule.matchesLoggedInUrl(entry), isFalse);
          expect(
            rule.matchesLoggedInUrl(entry.replace(query: 'q=public')),
            isFalse,
          );
          expect(rule.matchesLoggedInUrl(Uri.https(entry.host, '/')), isFalse);
          expect(rule.schema, 1);
          expect(rule.platformId, platformId);
          expect(rule.version, greaterThanOrEqualTo(1));
          expect(rule.isCompatibleWithApp('0.1.0'), isTrue);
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

    test('executes all 9 draft rules against local static HTTP fixtures (no external network)', () async {
      var freeMode = false;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        final host = req.headers.value('x-forwarded-host') ?? '';
        final path = req.uri.path;

        // 1. ChatGPT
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

        // 2. Claude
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

        // 3. RunningHub
        if (host == 'www.runninghub.cn' && path == '/user/vip') {
          final html = freeMode
              ? '<html><body><main><div class="vip-info"><span class="vip-plan-name">未开通</span></div></main></body></html>'
              : '<html><body><main><div class="vip-info">'
                    '<span class="vip-plan-name">基础版会员</span>'
                    '<span class="vip-expire-date">到期日：2027年1月25日</span>'
                    '<span class="vip-auto-renew">已开启自动续费</span>'
                    '<span class="vip-price">¥39.00/月</span>'
                    '</div></main></body></html>';
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.html
            ..write(html);
          await req.response.close();
          return;
        }

        // 4. Cursor
        if (host == 'www.cursor.com' && path == '/api/auth/stripe') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode(
                freeMode
                    ? {'membershipType': 'free', 'subscriptionStatus': 'none'}
                    : {'membershipType': 'pro', 'subscriptionStatus': 'active'},
              ),
            );
          await req.response.close();
          return;
        }
        if (host == 'www.cursor.com' && path == '/dashboard') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.html
            ..write(
              '<html><body><main>'
              '<span class="billing-renewal-date">Renews Jan 15, 2027</span>'
              '<span class="billing-plan-price">\$20.00/mo</span>'
              '</main></body></html>',
            );
          await req.response.close();
          return;
        }

        // 5. Midjourney
        if (host == 'www.midjourney.com' && path == '/account') {
          final html = freeMode
              ? '<html><body><main><span class="subscription-plan-name">No Active Plan</span><span class="subscription-status">inactive</span></main></body></html>'
              : '<html><body><main>'
                    '<span class="subscription-plan-name">Standard Plan</span>'
                    '<span class="subscription-renewal-date">Next billing: Feb 10, 2027</span>'
                    '<span class="subscription-status">Active</span>'
                    '<span class="subscription-price">\$30.00</span>'
                    '</main></body></html>';
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.html
            ..write(html);
          await req.response.close();
          return;
        }

        // 6. Perplexity
        if (host == 'www.perplexity.ai' && path == '/api/auth/session') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'user': freeMode
                    ? {
                        'subscription_tier': 'none',
                        'subscription_status': 'none',
                      }
                    : {
                        'subscription_tier': 'pro',
                        'subscription_status': 'active',
                        'subscription_source': 'stripe',
                      },
              }),
            );
          await req.response.close();
          return;
        }
        if (host == 'www.perplexity.ai' && path == '/settings/subscription') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.html
            ..write(
              '<html><body><main>'
              '<span class="subscription-renew-date">2027-03-05</span>'
              '<span class="subscription-price">\$20.00</span>'
              '</main></body></html>',
            );
          await req.response.close();
          return;
        }

        // 7. Netflix
        if (host == 'www.netflix.com' && path == '/account/membership') {
          final html = freeMode
              ? '<html><body><main><span data-uia="plan-label">No Membership</span><span data-uia="membership-status">Canceled</span></main></body></html>'
              : '<html><body><main>'
                    '<span data-uia="plan-label">Premium</span>'
                    '<span data-uia="next-billing-date">January 18, 2027</span>'
                    '<span data-uia="membership-status">Active</span>'
                    '<span data-uia="plan-price">\$22.99</span>'
                    '</main></body></html>';
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.html
            ..write(html);
          await req.response.close();
          return;
        }

        // 8. Bilibili
        if (host == 'api.bilibili.com' && path == '/x/web-interface/nav') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'code': 0,
                'data': freeMode
                    ? {
                        'isLogin': true,
                        'vipStatus': 0,
                        'vipType': 0,
                        'vipDueDate': 0,
                        'vip': {
                          'label': {'text': ''},
                        },
                        'vip_pay_type': 0,
                      }
                    : {
                        'isLogin': true,
                        'vipStatus': 1,
                        'vipType': 2,
                        'vipDueDate': 1801440000000, // 2027-02-01 UTC
                        'vip': {
                          'label': {'text': '年度大会员'},
                        },
                        'vip_pay_type': 1,
                      },
              }),
            );
          await req.response.close();
          return;
        }

        // 9. Spotify
        if (host == 'www.spotify.com' && path == '/account/overview/') {
          final html = freeMode
              ? '<html><body><main><span class="plan-name">Spotify Free</span></main></body></html>'
              : '<html><body><main>'
                    '<span class="plan-name">Premium Individual</span>'
                    '<span class="recurring-date">Jan 28, 2027</span>'
                    '<span class="billing-status">Renews</span>'
                    '<span class="recurring-price">\$11.99</span>'
                    '</main></body></html>';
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
          'www.cursor.com': server.port,
          'www.midjourney.com': server.port,
          'www.perplexity.ai': server.port,
          'www.netflix.com': server.port,
          'api.bilibili.com': server.port,
          'www.spotify.com': server.port,
        },
      );

      RuleBasedReaderAdapter adapterFor(String id) => RuleBasedReaderAdapter(
        rule: ReaderRule.parseJsonString(
          File('rules/$id.json').readAsStringSync(),
        ),
        executor: executor,
      );

      // Paid mode verification for all 9 platforms.
      final cgpt = (await adapterFor(
        'chatgpt',
      ).read(_account('chatgpt')) as ReadOk).snapshot;
      expect(cgpt.planName, 'Plus');
      expect(cgpt.nextDueDate, LocalDate(2027, 1, 20));
      expect(cgpt.autoRenew, isTrue);

      final claude = (await adapterFor(
        'claude',
      ).read(_account('claude')) as ReadOk).snapshot;
      expect(claude.planName, 'Pro');
      expect(claude.nextDueDate, LocalDate(2027, 2, 1));
      expect(claude.priceMinor, 2000);
      expect(claude.currency, 'USD');

      final rh = (await adapterFor(
        'runninghub',
      ).read(_account('runninghub')) as ReadOk).snapshot;
      expect(rh.planName, '基础版会员');
      expect(rh.nextDueDate, LocalDate(2027, 1, 25));
      expect(rh.priceMinor, 3900);
      expect(rh.currency, 'CNY');

      final cursor = (await adapterFor(
        'cursor',
      ).read(_account('cursor')) as ReadOk).snapshot;
      expect(cursor.planName, 'Pro');
      expect(cursor.nextDueDate, LocalDate(2027, 1, 15));
      expect(cursor.autoRenew, isTrue);
      expect(cursor.priceMinor, 2000);
      expect(cursor.currency, 'USD');

      final mj = (await adapterFor(
        'midjourney',
      ).read(_account('midjourney')) as ReadOk).snapshot;
      expect(mj.planName, 'Standard');
      expect(mj.nextDueDate, LocalDate(2027, 2, 10));
      expect(mj.autoRenew, isTrue);
      expect(mj.priceMinor, 3000);
      expect(mj.currency, 'USD');

      final pplx = (await adapterFor(
        'perplexity',
      ).read(_account('perplexity')) as ReadOk).snapshot;
      expect(pplx.planName, 'Pro');
      expect(pplx.nextDueDate, LocalDate(2027, 3, 5));
      expect(pplx.autoRenew, isTrue);
      expect(pplx.priceMinor, 2000);
      expect(pplx.currency, 'USD');

      final netflix = (await adapterFor(
        'netflix',
      ).read(_account('netflix')) as ReadOk).snapshot;
      expect(netflix.planName, 'Premium');
      expect(netflix.nextDueDate, LocalDate(2027, 1, 18));
      expect(netflix.autoRenew, isTrue);
      expect(netflix.priceMinor, 2299);
      expect(netflix.currency, 'USD');

      final bili = (await adapterFor(
        'bilibili',
      ).read(_account('bilibili')) as ReadOk).snapshot;
      expect(bili.planName, '年度大会员');
      expect(bili.nextDueDate, LocalDate(2027, 2, 1));
      expect(bili.autoRenew, isTrue);
      expect(bili.priceMinor, isNull);

      final spotify = (await adapterFor(
        'spotify',
      ).read(_account('spotify')) as ReadOk).snapshot;
      expect(spotify.planName, 'Premium Individual');
      expect(spotify.nextDueDate, LocalDate(2027, 1, 28));
      expect(spotify.autoRenew, isTrue);
      expect(spotify.priceMinor, 1199);
      expect(spotify.currency, 'USD');

      // Free mode: all 9 yield ReadNoSubscription via output.noSubscriptionWhen.
      freeMode = true;
      for (final id in allBundledPlatforms) {
        expect(
          await adapterFor(id).read(_account(id)),
          const ReadResult.noSubscription(),
          reason: '$id free account must return ReadNoSubscription',
        );
      }
    });
  });
}
