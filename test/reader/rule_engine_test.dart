import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/read_result.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reader/rule_engine/host_allowlist.dart';
import 'package:subtrack/reader/rule_engine/reader_rule.dart';
import 'package:subtrack/reader/rule_engine/rule_based_reader_adapter.dart';
import 'package:subtrack/reader/rule_engine/step_executor.dart';

import 'local_http_step_executor.dart';

Account _testAccount({String platformId = 'demo'}) => Account(
  id: 'acc-1',
  platformId: platformId,
  label: 'Test Account',
  sessionKey: '11111111-1111-4111-8111-111111111111',
  localUpdatedAt: DateTime.utc(2026, 12, 17),
);

class _StubExecutor implements StepExecutor {
  _StubExecutor({this.onRunSteps});

  final Future<Map<String, Object?>> Function(
    String sessionKey,
    List<Map<String, Object?>> steps,
    List<String> allowedHosts,
  )?
  onRunSteps;

  final cleared = <String>[];

  @override
  Future<Map<String, Object?>> runSteps(
    String sessionKey,
    List<Map<String, Object?>> steps, {
    required List<String> allowedHosts,
  }) async {
    return onRunSteps!(sessionKey, steps, allowedHosts);
  }

  @override
  Future<void> clear(String sessionKey) async => cleared.add(sessionKey);
}

void main() {
  group('HostAllowlist', () {
    test('enforces exact, wildcard, https-only and main-frame-only policy', () {
      final list = HostAllowlist(['chatgpt.com', '*.openai.com']);

      expect(list.allows(Uri.parse('https://chatgpt.com/x')), isTrue);
      expect(list.allows(Uri.parse('https://CHATGPT.com/')), isTrue);
      expect(list.allows(Uri.parse('https://auth.openai.com/login')), isTrue);
      expect(list.allows(Uri.parse('about:blank')), isTrue);

      expect(list.allows(Uri.parse('https://openai.com/')), isFalse);
      expect(list.allows(Uri.parse('https://evilopenai.com/')), isFalse);
      expect(list.allows(Uri.parse('http://chatgpt.com/')), isFalse);
      expect(list.allows(Uri.parse('https://chatgpt.com.evil.io/')), isFalse);
      expect(list.allows(null), isFalse);

      // Main-frame navigation blocked; sub-frame (e.g. captcha) allowed.
      final thirdParty = Uri.parse(
        'https://challenges.cloudflare.com/turnstile',
      );
      expect(list.allowsNavigation(thirdParty, isMainFrame: true), isFalse);
      expect(list.allowsNavigation(thirdParty, isMainFrame: false), isTrue);
    });
  });

  group('ReaderRule validation', () {
    Map<String, Object?> baseRule() => {
      'schema': 1,
      'platformId': 'demo',
      'version': 1,
      'minAppVersion': '0.1.0',
      'allowedHosts': ['demo.test'],
      'login': {
        'url': 'https://demo.test/login',
        'loggedInWhen': {'urlMatches': r'^https://demo\.test/home$'},
      },
      'steps': [
        {
          'id': 'auth',
          'type': 'fetchJson',
          'url': 'https://demo.test/api/session',
          'extract': {'token': r'$.token'},
          'sensitive': ['token'],
        },
        {
          'id': 'sub',
          'type': 'fetchJson',
          'url': 'https://demo.test/api/sub',
          'headers': {'Authorization': 'Bearer {{auth.token}}'},
          'extract': {'plan': r'$.plan'},
        },
      ],
      'output': {
        'planName': {'from': 'sub.plan'},
      },
    };

    test('parses valid rule and checks minAppVersion', () {
      final rule = ReaderRule.fromJson(baseRule());
      expect(rule.platformId, 'demo');
      expect(rule.isCompatibleWithApp('1.0.0'), isTrue);
      expect(rule.isCompatibleWithApp('0.0.9'), isFalse);
      expect(
        rule.matchesLoggedInUrl(Uri.parse('https://demo.test/home')),
        isTrue,
      );
      expect(
        rule.matchesLoggedInUrl(Uri.parse('https://evil.test/home')),
        isFalse,
      );
    });

    test('rejects disallowed login/step URLs and host templates', () {
      final badLogin = baseRule()
        ..['login'] = {
          'url': 'https://evil.test/login',
          'loggedInWhen': {'urlMatches': r'^https://demo\.test/'},
        };
      expect(
        () => ReaderRule.fromJson(badLogin),
        throwsA(isA<RuleFormatException>()),
      );

      final httpStep = baseRule()
        ..['steps'] = [
          {'id': 's1', 'type': 'navigate', 'url': 'http://demo.test/page'},
        ]
        ..['output'] = <String, Object?>{};
      expect(
        () => ReaderRule.fromJson(httpStep),
        throwsA(isA<RuleFormatException>()),
      );

      final hostTemplate = baseRule()
        ..['steps'] = [
          {
            'id': 'a',
            'type': 'fetchJson',
            'url': 'https://demo.test/a',
            'extract': {'h': r'$.h'},
          },
          {
            'id': 'b',
            'type': 'fetchJson',
            'url': 'https://{{a.h}}.demo.test/b',
          },
        ]
        ..['output'] = <String, Object?>{};
      expect(
        () => ReaderRule.fromJson(hostTemplate),
        throwsA(isA<RuleFormatException>()),
      );
    });

    test('forbids sensitive fields in output or via extract forwarding', () {
      final directLeak = baseRule()
        ..['output'] = {
          'planName': {'from': 'auth.token'},
        };
      expect(
        () => ReaderRule.fromJson(directLeak),
        throwsA(isA<RuleFormatException>()),
      );

      final transitiveLeak = baseRule()
        ..['steps'] = [
          ...(baseRule()['steps'] as List<Object?>),
          {
            'id': 'copy',
            'type': 'extract',
            'from': 'auth',
            'extract': {'leaked': r'$.token'},
          },
        ]
        ..['output'] = {
          'planName': {'from': 'copy.leaked'},
        };
      expect(
        () => ReaderRule.fromJson(transitiveLeak),
        throwsA(isA<RuleFormatException>()),
      );
    });

    test('rejects unknown step types and recursive descent JSONPath', () {
      final badType = baseRule()
        ..['steps'] = [
          {'id': 'x', 'type': 'evalJs', 'code': 'alert(1)'},
        ]
        ..['output'] = <String, Object?>{};
      expect(
        () => ReaderRule.fromJson(badType),
        throwsA(isA<RuleFormatException>()),
      );

      final badPath = baseRule()
        ..['steps'] = [
          {
            'id': 'x',
            'type': 'fetchJson',
            'url': 'https://demo.test/x',
            'extract': {'a': r'$..token'},
          },
        ]
        ..['output'] = <String, Object?>{};
      expect(
        () => ReaderRule.fromJson(badPath),
        throwsA(isA<RuleFormatException>()),
      );
    });
  });

  group('RuleBasedReaderAdapter with local HTTP server', () {
    late HttpServer server;
    late LocalHttpStepExecutor executor;
    late String scenario;

    setUp(() async {
      scenario = 'paid';
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        final path = req.uri.path;
        final auth = req.headers.value(HttpHeaders.authorizationHeader);
        final cookie = req.headers.value(HttpHeaders.cookieHeader) ?? '';

        if (path == '/api/auth/session') {
          if (!cookie.contains('sid=valid')) {
            req.response
              ..statusCode = 401
              ..write('unauthorized');
            await req.response.close();
            return;
          }
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'accessToken': 'secret-bearer-xyz'}));
          await req.response.close();
          return;
        }

        if (path == '/api/subscription') {
          if (scenario == 'fetch_redirect') {
            req.response
              ..statusCode = 302
              ..headers.set(
                HttpHeaders.locationHeader,
                'https://demo.test/login',
              );
            await req.response.close();
            return;
          }
          if (auth != 'Bearer secret-bearer-xyz') {
            req.response
              ..statusCode = 403
              ..write('forbidden');
            await req.response.close();
            return;
          }
          if (scenario == 'free') {
            req.response
              ..statusCode = 200
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode({
                  'plan': 'free',
                  'has_active': false,
                  'expires_at': null,
                }),
              );
            await req.response.close();
            return;
          }
          if (scenario == 'missing_fields') {
            req.response
              ..statusCode = 200
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode({
                  'plan': 'pro_monthly',
                  'has_active': true,
                  // expires_at and currency intentionally omitted; price without
                  // currency must normalize both to null.
                  'price_minor': 2000,
                }),
              );
            await req.response.close();
            return;
          }
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'plan': 'pro_monthly',
                'has_active': true,
                'expires_at': '2027-02-15T00:00:00Z',
                'will_renew': true,
                'price_minor': 2000,
                'currency': 'usd',
              }),
            );
          await req.response.close();
          return;
        }

        if (path == '/billing/redirect-evil') {
          req.response
            ..statusCode = 302
            ..headers.set(
              HttpHeaders.locationHeader,
              'https://evil.outside.test/phish',
            );
          await req.response.close();
          return;
        }

        if (path == '/billing/redirect-allowed') {
          req.response
            ..statusCode = 302
            ..headers.set(
              HttpHeaders.locationHeader,
              'https://sub.demo.test/billing/page',
            );
          await req.response.close();
          return;
        }

        if (path == '/billing/page') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.html
            ..write('''
              <!doctype html>
              <html><body>
                <iframe src="https://challenges.cloudflare.com/widget"></iframe>
                <div class="plan">VIP 年度会员</div>
                <div class="expire">到期时间：2027年3月1日</div>
                <div class="price">¥39.90 / 月</div>
                <div class="renew">已开启自动续费</div>
              </body></html>
            ''');
          await req.response.close();
          return;
        }

        req.response.statusCode = 404;
        await req.response.close();
      });

      executor = LocalHttpStepExecutor(
        hostPorts: {'demo.test': server.port, 'sub.demo.test': server.port},
      );
      executor.setCookie(_testAccount().sessionKey, 'sid', 'valid');
    });

    tearDown(() async {
      await server.close(force: true);
    });

    ReaderRule apiRule() => ReaderRule.fromJson({
      'schema': 1,
      'platformId': 'demo',
      'version': 1,
      'allowedHosts': ['demo.test', '*.demo.test'],
      'login': {
        'url': 'https://demo.test/login',
        'loggedInWhen': {'urlMatches': r'^https://demo\.test/(\?.*)?$'},
      },
      'steps': [
        {
          'id': 'session',
          'type': 'fetchJson',
          'url': 'https://demo.test/api/auth/session',
          'extract': {'accessToken': r'$.accessToken'},
          'sensitive': ['accessToken'],
        },
        {
          'id': 'sub',
          'type': 'fetchJson',
          'url': 'https://demo.test/api/subscription',
          'headers': {'Authorization': 'Bearer {{session.accessToken}}'},
          'extract': {
            'plan': r'$.plan',
            'hasActive': r'$.has_active',
            'expiresAt': r'$.expires_at',
            'willRenew': r'$.will_renew',
            'priceMinor': r'$.price_minor',
            'currency': r'$.currency',
          },
        },
      ],
      'output': {
        'noSubscriptionWhen': {
          'anyOf': [
            {
              'from': 'sub.plan',
              'in': ['free'],
            },
            {'from': 'sub.hasActive', 'equals': false},
          ],
        },
        'planName': {
          'from': 'sub.plan',
          'map': {'pro_monthly': 'Pro'},
        },
        'nextDueDate': {'from': 'sub.expiresAt', 'parse': 'iso8601'},
        'autoRenew': {'from': 'sub.willRenew', 'parse': 'bool'},
        'priceMinor': {'from': 'sub.priceMinor', 'parse': 'int'},
        'currency': {'from': 'sub.currency', 'parse': 'currency'},
      },
    });

    test('public responses with only blank selectors cannot confirm a subscription', () async {
      final adapter = RuleBasedReaderAdapter(
        rule: apiRule(),
        executor: _StubExecutor(
          onRunSteps: (_, _, _) async => {
            'sub': {'plan': ' ', 'expiresAt': null},
          },
        ),
      );
      expect(await adapter.read(_testAccount()), isA<ReadRuleError>());
    });

    test('reads paid subscription using templated sensitive token', () async {
      final adapter = RuleBasedReaderAdapter(
        rule: apiRule(),
        executor: executor,
      );
      final result = await adapter.read(_testAccount());

      expect(result, isA<ReadOk>());
      final snap = (result as ReadOk).snapshot;
      expect(snap.planName, 'Pro');
      expect(snap.nextDueDate, LocalDate(2027, 2, 15));
      expect(snap.autoRenew, isTrue);
      expect(snap.priceMinor, 2000);
      expect(snap.currency, 'USD');
    });

    test(
      'returns ReadNoSubscription when noSubscriptionWhen matches',
      () async {
        scenario = 'free';
        final adapter = RuleBasedReaderAdapter(
          rule: apiRule(),
          executor: executor,
        );
        expect(
          await adapter.read(_testAccount()),
          const ReadResult.noSubscription(),
        );
      },
    );

    test(
      'returns partial snapshot when extracted fields are missing',
      () async {
        scenario = 'missing_fields';
        final adapter = RuleBasedReaderAdapter(
          rule: apiRule(),
          executor: executor,
        );
        final result = await adapter.read(_testAccount());

        expect(result, isA<ReadOk>());
        final snap = (result as ReadOk).snapshot;
        expect(snap.planName, 'Pro');
        expect(snap.nextDueDate, isNull);
        expect(snap.autoRenew, isNull);
        // Price without currency must be cleared so the pair stays consistent.
        expect(snap.priceMinor, isNull);
        expect(snap.currency, isNull);
      },
    );

    test(
      'returns ReadNeedsLogin on HTTP 401 and on fetchJson redirect',
      () async {
        final account = _testAccount();
        final adapter = RuleBasedReaderAdapter(
          rule: apiRule(),
          executor: executor,
        );

        // Clear session cookie -> 401 -> ReadNeedsLogin.
        await adapter.logout(account);
        expect(executor.clearedSessions, [account.sessionKey]);
        expect(await adapter.read(account), const ReadResult.needsLogin());

        // Valid session cookie, but API redirects -> ReadNeedsLogin.
        executor.setCookie(account.sessionKey, 'sid', 'valid');
        scenario = 'fetch_redirect';
        expect(await adapter.read(account), const ReadResult.needsLogin());
      },
    );

    test('blocks main-frame redirect outside allowlist, allows allowed redirect and sub-frames', () async {
      final blockedRule = ReaderRule.fromJson({
        'schema': 1,
        'platformId': 'demo',
        'version': 1,
        'allowedHosts': ['demo.test', '*.demo.test'],
        'login': {
          'url': 'https://demo.test/login',
          'loggedInWhen': {'urlMatches': r'^https://demo\.test/$'},
        },
        'steps': [
          {
            'id': 'nav',
            'type': 'navigate',
            'url': 'https://demo.test/billing/redirect-evil',
          },
        ],
        'output': <String, Object?>{},
      });

      final blockedAdapter = RuleBasedReaderAdapter(
        rule: blockedRule,
        executor: executor,
      );
      final blockedResult = await blockedAdapter.read(_testAccount());
      expect(blockedResult, isA<ReadRuleError>());
      final err = blockedResult as ReadRuleError;
      expect(err.stepId, 'nav');
      expect(err.message, contains('hostNotAllowed'));

      // Redirect to allowed subdomain + embedded third-party iframe (sub-frame)
      // + domText extraction.
      final allowedRule = ReaderRule.fromJson({
        'schema': 1,
        'platformId': 'demo',
        'version': 1,
        'allowedHosts': ['demo.test', '*.demo.test'],
        'login': {
          'url': 'https://demo.test/login',
          'loggedInWhen': {'urlMatches': r'^https://demo\.test/$'},
        },
        'steps': [
          {
            'id': 'nav',
            'type': 'navigate',
            'url': 'https://demo.test/billing/redirect-allowed',
            'waitFor': {'selector': '.plan'},
          },
          {'id': 'plan', 'type': 'domText', 'selector': '.plan', 'as': 'name'},
          {
            'id': 'exp',
            'type': 'domText',
            'selector': '.expire',
            'regex': r'(\d{4}年\d{1,2}月\d{1,2}日)',
            'as': 'date',
          },
          {
            'id': 'price',
            'type': 'domText',
            'selector': '.price',
            'as': 'amount',
          },
          {
            'id': 'renew',
            'type': 'domText',
            'selector': '.renew',
            'as': 'flag',
          },
        ],
        'output': {
          'planName': {'from': 'plan.name', 'parse': 'string'},
          'nextDueDate': {'from': 'exp.date', 'parse': 'date'},
          'priceMinor': {'from': 'price.amount', 'parse': 'minorUnits'},
          'currency': {'from': 'price.amount', 'parse': 'currency'},
          'autoRenew': {
            'from': 'renew.flag',
            'map': {'已开启自动续费': true},
            'parse': 'bool',
          },
        },
      });

      final allowedAdapter = RuleBasedReaderAdapter(
        rule: allowedRule,
        executor: executor,
      );
      final okResult = await allowedAdapter.read(_testAccount());
      expect(okResult, isA<ReadOk>());
      final snap = (okResult as ReadOk).snapshot;
      expect(snap.planName, 'VIP 年度会员');
      expect(snap.nextDueDate, LocalDate(2027, 3, 1));
      expect(snap.priceMinor, 3990);
      expect(snap.currency, 'CNY');
      expect(snap.autoRenew, isTrue);
      // Sub-frame from third-party host was NOT blocked.
      expect(
        executor.loadedSubFrames,
        contains(Uri.parse('https://challenges.cloudflare.com/widget')),
      );
    });

    for (final (name, message, matcher) in [
      (
        'an empty session means signed out, not a broken rule',
        'missing value for {{session.accessToken}}',
        isA<ReadNeedsLogin>(),
      ),
      (
        'any other missing template value stays a rule error',
        'missing value for {{sub.plan}}',
        isA<ReadRuleError>(),
      ),
    ]) {
      test(name, () async {
        final adapter = RuleBasedReaderAdapter(
          rule: apiRule(),
          executor: _StubExecutor(
            onRunSteps: (_, _, _) async => throw PlatformException(
              code: 'templateError',
              message: message,
              details: {'stepId': 'sub'},
            ),
          ),
        );
        expect(await adapter.read(_testAccount()), matcher);
      });
    }

    test('redacts sensitive tokens in PlatformException error messages', () async {
      final stub = _StubExecutor(
        onRunSteps: (_, _, _) async {
          throw PlatformException(
            code: 'httpError',
            message:
                'failed with Authorization: Bearer very-secret-jwt cookie=abc',
            details: {'stepId': 'sub', 'status': 500},
          );
        },
      );
      final adapter = RuleBasedReaderAdapter(rule: apiRule(), executor: stub);
      final res = await adapter.read(_testAccount());
      expect(res, isA<ReadRuleError>());
      final err = res as ReadRuleError;
      expect(err.stepId, 'sub');
      expect(err.message, isNot(contains('very-secret-jwt')));
      expect(err.message, isNot(contains('cookie=abc')));
    });

    test('maps PlatformException(code: timeout) to TimeoutException with redaction', () async {
      final stub = _StubExecutor(
        onRunSteps: (_, _, _) async {
          throw PlatformException(
            code: 'timeout',
            message: 'timed out with Bearer top-secret-tok',
            details: {'stepId': 'sub'},
          );
        },
      );
      final adapter = RuleBasedReaderAdapter(rule: apiRule(), executor: stub);
      await expectLater(
        () => adapter.read(_testAccount()),
        throwsA(
          isA<TimeoutException>().having(
            (e) => e.message,
            'message',
            isNot(contains('top-secret-tok')),
          ),
        ),
      );
    });

    test(
      'rejects bare root \$ and wildcard * JSONPaths and non-scalar evalString',
      () async {
        Map<String, Object?> withPath(String path) => {
          'schema': 1,
          'platformId': 'demo',
          'version': 1,
          'allowedHosts': ['demo.test'],
          'login': {
            'url': 'https://demo.test/login',
            'loggedInWhen': {'urlMatches': r'^https://demo\.test/$'},
          },
          'steps': [
            {
              'id': 's',
              'type': 'fetchJson',
              'url': 'https://demo.test/api',
              'extract': {'val': path},
            },
          ],
          'output': {
            'planName': {'from': 's.val'},
          },
        };

        for (final forbidden in const [
          r'$',
          r'$.*',
          r'$.user.*',
          r'$.items[*]',
          r"$['*']",
          r'$["*"]',
        ]) {
          expect(
            () => ReaderRule.fromJson(withPath(forbidden)),
            throwsA(isA<RuleFormatException>()),
            reason: 'JSONPath $forbidden must be rejected',
          );
        }

        // Non-scalar Map/List values returned by executor must not be dumped
        // via .toString() into planName.
        final validRule = ReaderRule.fromJson(withPath(r'$.plan'));
        final mapStub = _StubExecutor(
          onRunSteps: (_, _, _) async => {
            's': {
              'val': {'nested': 'secret', 'token': 'abc'},
            },
          },
        );
        final mapRes = await RuleBasedReaderAdapter(
          rule: validRule,
          executor: mapStub,
        ).read(_testAccount());
        expect(mapRes, isA<ReadRuleError>());

        final listStub = _StubExecutor(
          onRunSteps: (_, _, _) async => {
            's': {
              'val': ['a', 'b'],
            },
          },
        );
        final listRes = await RuleBasedReaderAdapter(
          rule: validRule,
          executor: listStub,
        ).read(_testAccount());
        expect(listRes, isA<ReadRuleError>());
      },
    );

    test('auto-isolates sensitive field names even without explicit sensitive list', () async {
      // Allowed: extracting access_token without explicit `sensitive` and using
      // it only in a subsequent step header (not mapped to output).
      final internalUseRule = ReaderRule.fromJson({
        'schema': 1,
        'platformId': 'demo',
        'version': 1,
        'allowedHosts': ['demo.test'],
        'login': {
          'url': 'https://demo.test/login',
          'loggedInWhen': {'urlMatches': r'^https://demo\.test/$'},
        },
        'steps': [
          {
            'id': 'auth',
            'type': 'fetchJson',
            'url': 'https://demo.test/api/auth',
            'extract': {'tok': r'$.access_token'},
          },
          {
            'id': 'sub',
            'type': 'fetchJson',
            'url': 'https://demo.test/api/sub',
            'headers': {'Authorization': 'Bearer {{auth.tok}}'},
            'extract': {'plan': r'$.plan'},
          },
        ],
        'output': {
          'planName': {'from': 'sub.plan'},
        },
      });
      expect(internalUseRule.sensitiveFieldsByStep['auth'], contains('tok'));

      // Forbidden: mapping any sensitive alias OR sensitive JSONPath leaf to output.
      for (final sensitiveName in const [
        'token',
        'access_token',
        'refresh_token',
        'cookie',
        'authorization',
        'password',
        'secret',
        'session',
        'api_key',
        'credential',
        'jwt',
        'csrf_token',
      ]) {
        final leakedByLeaf = {
          'schema': 1,
          'platformId': 'demo',
          'version': 1,
          'allowedHosts': ['demo.test'],
          'login': {
            'url': 'https://demo.test/login',
            'loggedInWhen': {'urlMatches': r'^https://demo\.test/$'},
          },
          'steps': [
            {
              'id': 's',
              'type': 'fetchJson',
              'url': 'https://demo.test/api',
              'extract': {'harmlessAlias': '\$.user.$sensitiveName'},
            },
          ],
          'output': {
            'planName': {'from': 's.harmlessAlias'},
          },
        };
        expect(
          () => ReaderRule.fromJson(leakedByLeaf),
          throwsA(isA<RuleFormatException>()),
          reason: 'Leaf $sensitiveName must be blocked from output',
        );
      }

      // Runtime sanitization strips sensitive keys even if returned by a
      // non-native executor.
      final stub = _StubExecutor(
        onRunSteps: (_, _, _) async => {
          'auth': {'tok': 'should-be-stripped', 'cookie': 'sid=123'},
          'sub': {'plan': 'Plus', 'access_token': 'leak-attempt'},
        },
      );
      final res = await RuleBasedReaderAdapter(
        rule: internalUseRule,
        executor: stub,
      ).read(_testAccount());
      expect(res, isA<ReadOk>());
      expect((res as ReadOk).snapshot.planName, 'Plus');
    });

    test('rejects about:blank URLs and malformed/overbroad allowedHosts', () {
      Map<String, Object?> ruleWith({
        List<String> hosts = const ['demo.test'],
        String loginUrl = 'https://demo.test/login',
        String stepUrl = 'https://demo.test/api',
      }) => {
        'schema': 1,
        'platformId': 'demo',
        'version': 1,
        'allowedHosts': hosts,
        'login': {
          'url': loginUrl,
          'loggedInWhen': {'urlMatches': r'^https://demo\.test/$'},
        },
        'steps': [
          {'id': 's', 'type': 'navigate', 'url': stepUrl},
        ],
        'output': <String, Object?>{},
      };

      // about:blank must be rejected in login.url and step.url.
      expect(
        () => ReaderRule.fromJson(ruleWith(loginUrl: 'about:blank')),
        throwsA(isA<RuleFormatException>()),
      );
      expect(
        () => ReaderRule.fromJson(ruleWith(stepUrl: 'about:blank')),
        throwsA(isA<RuleFormatException>()),
      );

      // Overbroad / malformed allowedHosts entries must be rejected.
      for (final badHost in const [
        '*',
        '*.com',
        '*.cn',
        'demo.test:443',
        'user@demo.test',
        'demo .test',
        'com',
        'a.*.demo.test',
      ]) {
        expect(
          () => ReaderRule.fromJson(ruleWith(hosts: [badHost])),
          throwsA(isA<RuleFormatException>()),
          reason: 'allowedHosts entry "$badHost" must be rejected',
        );
      }
    });
  });
}
