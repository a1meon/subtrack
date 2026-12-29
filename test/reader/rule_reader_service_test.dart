import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/read_result.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/entities/subscription_snapshot.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/domain/value_objects/money.dart';
import 'package:subtrack/reader/rule_reader_service.dart';
import 'package:subtrack/reader/rule_store.dart';
import 'package:subtrack/reader/rule_verifier.dart';

import '../data/local/local_test_env.dart';
import 'local_http_step_executor.dart';
import 'test_keys.dart';

class _SingleRuleBundle implements RuleBundleLoader {
  _SingleRuleBundle(this.rules);

  final Map<String, String> rules;

  @override
  Future<String?> loadRuleJson(String platformId) async => rules[platformId];
}

void main() {
  group('RuleReaderService', () {
    late LocalTestEnv env;
    late HttpServer server;
    late LocalHttpStepExecutor executor;
    late RuleReaderService service;
    late String mode;

    setUp(() async {
      mode = 'paid';
      env = LocalTestEnv(now: DateTime.utc(2026, 12, 17, 10));
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        if (req.uri.path == '/api/sub') {
          final cookie = req.headers.value(HttpHeaders.cookieHeader) ?? '';
          if (!cookie.contains('auth=ok')) {
            req.response.statusCode = 401;
            await req.response.close();
            return;
          }
          if (mode == 'free') {
            req.response
              ..statusCode = 200
              ..headers.contentType = ContentType.json
              ..write(jsonEncode({'plan': 'free'}));
          } else if (mode == 'error') {
            req.response.statusCode = 500;
          } else {
            req.response
              ..statusCode = 200
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode({
                  'plan': 'plus',
                  'due': '2027-01-15',
                  'renew': true,
                  'price': 2000,
                  'currency': 'USD',
                }),
              );
          }
          await req.response.close();
          return;
        }
        req.response.statusCode = 404;
        await req.response.close();
      });

      executor = LocalHttpStepExecutor(
        hostPorts: {'chatgpt.test': server.port},
      );
      final chatgptRule = jsonEncode({
        'schema': 1,
        'platformId': 'chatgpt',
        'version': 1,
        'allowedHosts': ['chatgpt.test'],
        'login': {
          'url': 'https://chatgpt.test/auth/login',
          'loggedInWhen': {'urlMatches': r'^https://chatgpt\.test/(\?.*)?$'},
        },
        'steps': [
          {
            'id': 'sub',
            'type': 'fetchJson',
            'url': 'https://chatgpt.test/api/sub',
            'extract': {
              'plan': r'$.plan',
              'due': r'$.due',
              'renew': r'$.renew',
              'price': r'$.price',
              'currency': r'$.currency',
            },
          },
        ],
        'output': {
          'noSubscriptionWhen': {
            'from': 'sub.plan',
            'in': ['free'],
          },
          'planName': {
            'from': 'sub.plan',
            'map': {'plus': 'Plus'},
          },
          'nextDueDate': {'from': 'sub.due', 'parse': 'iso8601'},
          'autoRenew': {'from': 'sub.renew', 'parse': 'bool'},
          'priceMinor': {'from': 'sub.price', 'parse': 'int'},
          'currency': {'from': 'sub.currency', 'parse': 'currency'},
        },
      });

      final store = RuleStore(
        verifier: RuleVerifier(publicKeyBase64: testRulePublicKeyBase64),
        bundleLoader: _SingleRuleBundle({'chatgpt': chatgptRule}),
        clock: env.clock,
      );
      service = RuleReaderService(
        db: env.db,
        ruleStore: store,
        stepExecutor: executor,
        clock: env.clock,
      );
    });

    tearDown(() async {
      await server.close(force: true);
      await env.dispose();
    });

    test(
      'prepareLogin returns LoginSpec and logout clears session and readStatus',
      () async {
        final account = await env.accounts.create(
          platformId: 'chatgpt',
          label: 'Work',
        );
        final spec = await service.prepareLogin(account.id);
        expect(spec.sessionKey, account.sessionKey);
        expect(spec.loginUrl, Uri.parse('https://chatgpt.test/auth/login'));
        expect(spec.allowedHosts, ['chatgpt.test']);
        expect(spec.isLoggedIn(Uri.parse('https://chatgpt.test/')), isFalse);
        expect(
          spec.isLoggedIn(Uri.parse('https://chatgpt.test/auth/login')),
          isFalse,
        );

        // Unsupported platform throws UnsupportedError.
        final custom = await env.accounts.create(
          platformId: 'unknown-platform',
          label: 'Custom',
        );
        await expectLater(
          () => service.prepareLogin(custom.id),
          throwsA(isA<UnsupportedError>()),
        );

        // Log in, read, then logout -> session cleared and readStatus reset.
        executor.setCookie(account.sessionKey, 'auth', 'ok');
        expect(await service.refresh(account.id), isA<ReadOk>());
        expect(
          (await env.accounts.find(account.id))!.readStatus,
          ReadStatus.ok,
        );

        await service.logout(account.id);
        expect(executor.clearedSessions, [account.sessionKey]);
        final afterLogout = (await env.accounts.find(account.id))!;
        expect(afterLogout.readStatus, ReadStatus.never);
        expect(afterLogout.lastReadAt, isNull);
      },
    );

    test(
      'refresh updates local-only readStatus without marking account dirty',
      () async {
        final account = await env.accounts.create(
          platformId: 'chatgpt',
          label: 'Personal',
        );
        // Mark account clean as if already synced.
        await env.db.customStatement(
          'UPDATE accounts SET dirty = 0 WHERE id = ?',
          [account.id],
        );

        // Missing cookie -> ReadNeedsLogin.
        expect(
          await service.refresh(account.id),
          const ReadResult.needsLogin(),
        );
        expect(
          (await env.accounts.find(account.id))!.readStatus,
          ReadStatus.needsLogin,
        );

        // Logged in + free -> ReadNoSubscription, readStatus ok.
        executor.setCookie(account.sessionKey, 'auth', 'ok');
        mode = 'free';
        expect(
          await service.refresh(account.id),
          const ReadResult.noSubscription(),
        );
        final afterFree = (await env.accounts.find(account.id))!;
        expect(afterFree.readStatus, ReadStatus.ok);
        expect(afterFree.lastReadAt, env.clock.now().toUtc());

        // Server 500 -> ReadRuleError, readStatus ruleError.
        mode = 'error';
        expect(await service.refresh(account.id), isA<ReadRuleError>());
        expect(
          (await env.accounts.find(account.id))!.readStatus,
          ReadStatus.ruleError,
        );

        // Confirm local-only status updates never marked the account dirty.
        final row = await (env.db.select(
          env.db.accounts,
        )..where((t) => t.id.equals(account.id))).getSingle();
        expect(row.dirty, isFalse);
      },
    );

    test('applySnapshot creates initial subscription and handles manualFields conflicts', () async {
      final account = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'Work',
      );

      // First read inserts a new webReader subscription.
      final firstConflicts = await service.applySnapshot(
        account.id,
        SubscriptionSnapshot(
          planName: 'Plus',
          nextDueDate: LocalDate(2027, 1, 15),
          autoRenew: true,
          priceMinor: 2000,
          currency: 'USD',
        ),
      );
      expect(firstConflicts, isEmpty);
      final initialList = await env.subscriptions.watchActive().first;
      expect(initialList, hasLength(1));
      final sub = initialList.single;
      expect(sub.source, DataSource.webReader);
      expect(sub.planName, 'Plus');

      // User manually edits nextDueDate and planName.
      await env.subscriptions.upsert(
        SubscriptionDraft(
          id: sub.id,
          accountId: account.id,
          planName: 'Plus Custom',
          priceMinor: 2000,
          currency: 'USD',
          cycle: BillingCycle.monthly,
          anchorDate: LocalDate(2027, 1, 15),
          nextDueDate: LocalDate(2027, 1, 20),
          autoRenew: true,
          editedFields: const {'planName', 'nextDueDate'},
        ),
      );

      // Next read has different planName, nextDueDate, autoRenew, and price.
      // autoRenew and priceMinor are NOT manual -> applied silently.
      // planName and nextDueDate ARE manual -> returned as FieldConflict.
      final conflicts = await service.applySnapshot(
        account.id,
        SubscriptionSnapshot(
          planName: 'Pro',
          nextDueDate: LocalDate(2027, 2, 1),
          autoRenew: false,
          priceMinor: 20000,
          currency: 'USD',
        ),
      );
      expect(conflicts.map((c) => c.field), ['planName', 'nextDueDate']);

      var current = (await env.subscriptions.watchActive().first).single;
      expect(current.autoRenew, isFalse);
      expect(current.priceMinor, 20000);
      expect(current.planName, 'Plus Custom');
      expect(current.nextDueDate, LocalDate(2027, 1, 20));

      // Resolve planName -> useRead: true (applies value & removes from manualFields).
      await service.resolveConflict(sub.id, 'planName', useRead: true);
      // Resolve nextDueDate -> useRead: false (keeps user's value & manualField).
      await service.resolveConflict(sub.id, 'nextDueDate', useRead: false);

      current = (await env.subscriptions.watchActive().first).single;
      expect(current.planName, 'Pro');
      expect(current.nextDueDate, LocalDate(2027, 1, 20));
      expect(current.manualFields, {'nextDueDate'});
    });

    test(
      'the signed-in name replaces automatic labels only, and syncs',
      () async {
        Future<String> labelAfterRead(String label) async {
          final a = await env.accounts.create(
            platformId: 'chatgpt',
            label: label,
          );
          await service.applySnapshot(
            a.id,
            SubscriptionSnapshot(
              planName: 'Plus',
              accountName: 'me@example.com',
              nextDueDate: LocalDate(2027, 1, 15),
            ),
          );
          final row = await (env.db.select(
            env.db.accounts,
          )..where((t) => t.id.equals(a.id))).getSingle();
          expect(row.dirty, isTrue);
          return row.label;
        }

        expect(await labelAfterRead('工作号'), '工作号');
        expect(await labelAfterRead('默认账号'), 'me@example.com');
        // The name is taken, so a second account keeps its own label.
        expect(await labelAfterRead('账号 2'), '账号 2');
      },
    );

    test('priceMinor conflicts carry Money with each side currency and resolve cleanly', () async {
      final account = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'Work',
      );
      await service.applySnapshot(
        account.id,
        SubscriptionSnapshot(
          planName: 'Plus',
          nextDueDate: LocalDate(2027, 1, 15),
          autoRenew: true,
          priceMinor: 2000,
          currency: 'USD',
        ),
      );
      final sub = (await env.subscriptions.watchActive().first).single;

      // User manually changes price to ¥25.00 (different amount & currency).
      await env.subscriptions.upsert(
        SubscriptionDraft(
          id: sub.id,
          accountId: account.id,
          planName: 'Plus',
          priceMinor: 2500,
          currency: 'CNY',
          cycle: BillingCycle.monthly,
          anchorDate: LocalDate(2027, 1, 15),
          nextDueDate: LocalDate(2027, 1, 15),
          autoRenew: true,
          editedFields: const {'priceMinor', 'currency'},
        ),
      );

      final conflicts = await service.applySnapshot(
        account.id,
        SubscriptionSnapshot(
          planName: 'Plus',
          nextDueDate: LocalDate(2027, 1, 15),
          autoRenew: true,
          priceMinor: 2000,
          currency: 'USD',
        ),
      );
      final priceConflict = conflicts.firstWhere(
        (c) => c.field == 'priceMinor',
      );
      expect(
        priceConflict.currentValue,
        const Money(priceMinor: 2500, currency: 'CNY'),
      );
      expect(
        priceConflict.readValue,
        const Money(priceMinor: 2000, currency: 'USD'),
      );

      // Resolving priceMinor + currency applies raw minor units & currency.
      await service.resolveConflict(sub.id, 'priceMinor', useRead: true);
      await service.resolveConflict(sub.id, 'currency', useRead: true);
      final after = (await env.subscriptions.watchActive().first).single;
      expect(after.priceMinor, 2000);
      expect(after.currency, 'USD');
      expect(after.manualFields, isEmpty);
    });

    test('priceMinor conflict from unknown local price resolves both price and currency', () async {
      final account = await env.accounts.create(
        platformId: 'chatgpt',
        label: 'UnknownPrice',
      );
      // Initial partial snapshot creates a subscription with unknown price.
      await service.applySnapshot(
        account.id,
        SubscriptionSnapshot(
          planName: 'Plus',
          nextDueDate: LocalDate(2027, 1, 15),
        ),
      );
      final sub = (await env.subscriptions.watchActive().first).single;
      await env.db.customStatement(
        'UPDATE subscriptions SET manual_fields = ? WHERE id = ?',
        ['["priceMinor"]', sub.id],
      );

      final conflicts = await service.applySnapshot(
        account.id,
        const SubscriptionSnapshot(priceMinor: 2000, currency: 'USD'),
      );
      expect(conflicts, hasLength(1));
      expect(conflicts.single.field, 'priceMinor');
      expect(conflicts.single.currentValue, isNull);
      expect(
        conflicts.single.readValue,
        const Money(priceMinor: 2000, currency: 'USD'),
      );

      await service.resolveConflict(sub.id, 'priceMinor', useRead: true);
      final after = (await env.subscriptions.watchActive().first).single;
      expect(after.priceMinor, 2000);
      expect(after.currency, 'USD');
      expect(after.manualFields, isEmpty);
    });
  });
}
