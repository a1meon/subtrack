import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/reader/rule_store.dart';
import 'package:subtrack/reader/rule_verifier.dart';

import '../../tool/ed25519_signer.dart';
import 'test_keys.dart';

class _MapBundleLoader implements RuleBundleLoader {
  _MapBundleLoader(this.files);

  final Map<String, String> files;

  @override
  Future<String?> loadRuleJson(String platformId) async => files[platformId];
}

Map<String, Object?> _ruleDoc({
  required String platformId,
  required int version,
  String minAppVersion = '0.1.0',
}) => {
  'schema': 1,
  'platformId': platformId,
  'version': version,
  'minAppVersion': minAppVersion,
  'allowedHosts': ['$platformId.test'],
  'login': {
    'url': 'https://$platformId.test/login',
    'loggedInWhen': {'urlMatches': '^https://$platformId\\.test/\$'},
  },
  'steps': [
    {
      'id': 's',
      'type': 'fetchJson',
      'url': 'https://$platformId.test/api',
      'extract': {'plan': r'$.plan'},
    },
  ],
  'output': {
    'planName': {'from': 's.plan'},
  },
};

Map<String, Object?> _indexDoc(List<(String id, int version)> entries) => {
  'schema': 1,
  'platforms': [
    for (final (id, version) in entries)
      {
        'platformId': id,
        'displayName': id.toUpperCase(),
        'monogram': id[0].toUpperCase(),
        'color': {'light': '#10A37F', 'dark': '#0E8F70'},
        'category': 'ai',
        'homepageUrl': 'https://$id.test',
        'supportsInAppRead': true,
        'ruleVersion': version,
      },
  ],
};

void main() {
  group('RuleStore with local HTTP server', () {
    late HttpServer server;
    late Map<String, String> servedBodies;
    late Map<String, String> servedEtags;
    late int indexRequests;

    setUp(() async {
      servedBodies = {};
      servedEtags = {};
      indexRequests = 0;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        final name = req.uri.path.replaceFirst(RegExp('^/'), '');
        if (name == 'index.json') indexRequests++;
        final body = servedBodies[name];
        if (body == null) {
          req.response.statusCode = 404;
          await req.response.close();
          return;
        }
        final etag = servedEtags[name];
        if (etag != null &&
            req.headers.value(HttpHeaders.ifNoneMatchHeader) == etag) {
          req.response
            ..statusCode = HttpStatus.notModified
            ..headers.set(HttpHeaders.etagHeader, etag);
          await req.response.close();
          return;
        }
        req.response.statusCode = HttpStatus.ok;
        if (etag != null) {
          req.response.headers.set(HttpHeaders.etagHeader, etag);
        }
        req.response
          ..headers.contentType = ContentType.json
          ..write(body);
        await req.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
    });

    RuleStore buildStore({
      required Map<String, String> bundled,
      InMemoryRuleCache? cache,
      DateTime? now,
      String? publicKeyBase64,
      bool verifyBundled = false,
    }) {
      return RuleStore(
        verifier: RuleVerifier(
          publicKeyBase64: publicKeyBase64 ?? testRulePublicKeyBase64,
        ),
        bundleLoader: _MapBundleLoader(bundled),
        cache: cache,
        remoteFetcher: HttpRemoteRuleFetcher(
          baseUri: Uri.parse('http://127.0.0.1:${server.port}/'),
        ),
        clock: FixedClock(now ?? DateTime.utc(2026, 12, 17, 10)),
        verifyBundled: verifyBundled,
      );
    }

    test(
      'downloads verified newer rule, uses ETag 304 and respects 24h cadence',
      () async {
        final bundledV1 = jsonEncode(
          _ruleDoc(platformId: 'chatgpt', version: 1),
        );
        final remoteV2 = jsonEncode(
          signRuleDocument(
            _ruleDoc(platformId: 'chatgpt', version: 2),
            testRulePrivateSeed,
          ),
        );
        final signedIndex = jsonEncode(
          signRuleDocument(_indexDoc([('chatgpt', 2)]), testRulePrivateSeed),
        );
        servedBodies['index.json'] = signedIndex;
        servedEtags['index.json'] = '"idx-v2"';
        servedBodies['chatgpt.json'] = remoteV2;
        servedEtags['chatgpt.json'] = '"cgpt-v2"';

        final cache = InMemoryRuleCache();
        final store = buildStore(bundled: {'chatgpt': bundledV1}, cache: cache);

        // Before sync: bundled v1.
        expect((await store.getRule('chatgpt'))?.version, 1);

        // Sync fetches signed v2 and caches verified catalog.
        final report = await store.checkForUpdates();
        expect(report.updatedPlatforms, ['chatgpt']);
        expect(report.rejectedPlatforms, isEmpty);
        expect((await store.getRule('chatgpt'))?.version, 2);
        final catalog = await store.loadVerifiedCatalog();
        expect(catalog, hasLength(1));
        expect(catalog!.single.platformId, 'chatgpt');

        // Within 24h -> skipped without hitting network.
        final skipped = await store.checkForUpdates();
        expect(skipped.skippedReason, 'within_check_interval');
        expect(indexRequests, 1);

        // Force check -> sends If-None-Match -> 304 Not Modified.
        final notMod = await store.checkForUpdates(force: true);
        expect(notMod.notModified, isTrue);
        expect(indexRequests, 2);
      },
    );

    test('rejects tampered remote rule and tampered index, keeping bundled fallback', () async {
      final bundledV1 = jsonEncode(_ruleDoc(platformId: 'chatgpt', version: 1));

      // 1) Tampered index.json is rejected completely.
      final badIndex = signRuleDocument(
        _indexDoc([('chatgpt', 3)]),
        testRulePrivateSeed,
      );
      (badIndex['platforms'] as List<Object?>).add({
        'platformId': 'evil',
        'displayName': 'Evil',
        'monogram': 'E',
        'color': {'light': '#000000', 'dark': '#000000'},
        'category': 'other',
        'supportsInAppRead': true,
        'ruleVersion': 99,
      });
      servedBodies['index.json'] = jsonEncode(badIndex);

      final store = buildStore(bundled: {'chatgpt': bundledV1});
      final badIndexReport = await store.checkForUpdates(force: true);
      expect(badIndexReport.indexRejected, isTrue);
      expect(await store.loadVerifiedCatalog(), isNull);
      expect((await store.getRule('chatgpt'))?.version, 1);

      // 2) Valid index.json, but remote rule signed with wrong key is rejected.
      servedBodies['index.json'] = jsonEncode(
        signRuleDocument(_indexDoc([('chatgpt', 2)]), testRulePrivateSeed),
      );
      servedBodies['chatgpt.json'] = jsonEncode(
        signRuleDocument(
          _ruleDoc(platformId: 'chatgpt', version: 2),
          otherTestPrivateSeed,
        ),
      );

      final badRuleReport = await store.checkForUpdates(force: true);
      expect(badRuleReport.updatedPlatforms, isEmpty);
      expect(badRuleReport.rejectedPlatforms, ['chatgpt']);
      expect((await store.getRule('chatgpt'))?.version, 1);
    });

    test(
      'evicts tampered cached remote rule on read and falls back to bundled',
      () async {
        final bundledV1 = jsonEncode(
          _ruleDoc(platformId: 'chatgpt', version: 1),
        );
        final cache = InMemoryRuleCache();
        await cache.write('reader_rule_chatgpt', {
          'raw': jsonEncode(_ruleDoc(platformId: 'chatgpt', version: 99)),
        });

        final store = buildStore(bundled: {'chatgpt': bundledV1}, cache: cache);
        final rule = await store.getRule('chatgpt');
        expect(rule?.version, 1);
        // Tampered entry was evicted from cache.
        expect(await cache.read('reader_rule_chatgpt'), isNull);
      },
    );

    test(
      'rejects verified rule whose minAppVersion exceeds current app',
      () async {
        final futureRule = jsonEncode(
          signRuleDocument(
            _ruleDoc(platformId: 'chatgpt', version: 5, minAppVersion: '9.0.0'),
            testRulePrivateSeed,
          ),
        );
        final store = buildStore(bundled: const {});
        expect(
          store.loadVerifiedRule(futureRule, expectedPlatformId: 'chatgpt'),
          isNull,
        );
      },
    );

    test('rejects replay downgrade of an older validly-signed rule', () async {
      final bundledV1 = jsonEncode(_ruleDoc(platformId: 'chatgpt', version: 1));
      final signedV2 = jsonEncode(
        signRuleDocument(
          _ruleDoc(platformId: 'chatgpt', version: 2),
          testRulePrivateSeed,
        ),
      );
      final signedV1 = jsonEncode(
        signRuleDocument(
          _ruleDoc(platformId: 'chatgpt', version: 1),
          testRulePrivateSeed,
        ),
      );

      final cache = InMemoryRuleCache();
      final store = buildStore(bundled: {'chatgpt': bundledV1}, cache: cache);

      // Case 1: index advertises v3, but server replays validly-signed v2.
      servedBodies['index.json'] = jsonEncode(
        signRuleDocument(_indexDoc([('chatgpt', 3)]), testRulePrivateSeed),
      );
      servedBodies['chatgpt.json'] = signedV2;

      final r1 = await store.checkForUpdates();
      expect(r1.updatedPlatforms, isEmpty);
      expect(r1.rejectedPlatforms, ['chatgpt']);
      expect((await store.getRule('chatgpt'))?.version, 1);
      expect(await cache.read('reader_rule_chatgpt'), isNull);

      // Upgrade cleanly to v2 first.
      servedBodies['index.json'] = jsonEncode(
        signRuleDocument(_indexDoc([('chatgpt', 2)]), testRulePrivateSeed),
      );
      final r2 = await store.checkForUpdates();
      expect(r2.updatedPlatforms, ['chatgpt']);
      expect((await store.getRule('chatgpt'))?.version, 2);

      // Case 2: local is v2, index advertises v3, server replays validly-signed v1.
      servedBodies['index.json'] = jsonEncode(
        signRuleDocument(_indexDoc([('chatgpt', 3)]), testRulePrivateSeed),
      );
      servedBodies['chatgpt.json'] = signedV1;

      final r3 = await store.checkForUpdates(force: true);
      expect(r3.updatedPlatforms, isEmpty);
      expect(r3.rejectedPlatforms, ['chatgpt']);
      expect((await store.getRule('chatgpt'))?.version, 2);
      final cachedRaw =
          (await cache.read('reader_rule_chatgpt'))?['raw'] as String;
      expect(jsonDecode(cachedRaw), containsPair('version', 2));
    });

    test('retries failed platform on next check without getting stuck behind ETag 304', () async {
      final bundledChatgpt = jsonEncode(
        _ruleDoc(platformId: 'chatgpt', version: 1),
      );
      final bundledClaude = jsonEncode(
        _ruleDoc(platformId: 'claude', version: 1),
      );
      final remoteChatgptV2 = jsonEncode(
        signRuleDocument(
          _ruleDoc(platformId: 'chatgpt', version: 2),
          testRulePrivateSeed,
        ),
      );
      final remoteClaudeV2 = jsonEncode(
        signRuleDocument(
          _ruleDoc(platformId: 'claude', version: 2),
          testRulePrivateSeed,
        ),
      );

      servedBodies['index.json'] = jsonEncode(
        signRuleDocument(
          _indexDoc([('chatgpt', 2), ('claude', 2)]),
          testRulePrivateSeed,
        ),
      );
      servedEtags['index.json'] = '"idx-both-v2"';
      servedBodies['chatgpt.json'] = remoteChatgptV2;
      // claude.json is initially missing (HTTP 404).

      final cache = InMemoryRuleCache();
      final store = buildStore(
        bundled: {'chatgpt': bundledChatgpt, 'claude': bundledClaude},
        cache: cache,
      );

      // First run: chatgpt upgrades to v2, claude fails.
      final first = await store.checkForUpdates();
      expect(first.updatedPlatforms, ['chatgpt']);
      expect(first.rejectedPlatforms, ['claude']);
      expect((await store.getRule('chatgpt'))?.version, 2);
      expect((await store.getRule('claude'))?.version, 1);

      // Now claude.json becomes available while index.json keeps the same ETag.
      servedBodies['claude.json'] = remoteClaudeV2;

      // Second run (without force, same timestamp): must NOT be blocked by 24h
      // throttle or 304 and must upgrade claude to v2.
      final second = await store.checkForUpdates();
      expect(second.skippedReason, isNull);
      expect(second.updatedPlatforms, ['claude']);
      expect(second.rejectedPlatforms, isEmpty);
      expect((await store.getRule('claude'))?.version, 2);

      // Even if a cached rule is later evicted while index ETag still yields 304,
      // checkForUpdates(force: true) must detect the behind platform and re-fetch.
      await cache.write('reader_rule_claude', null);
      store.clearMemoryCache();
      expect((await store.getRule('claude'))?.version, 1);

      final third = await store.checkForUpdates(force: true);
      expect(third.updatedPlatforms, ['claude']);
      expect(third.rejectedPlatforms, isEmpty);
      expect((await store.getRule('claude'))?.version, 2);
    });

    test('exposes read-only RuleStoreStatus across bundled load, OTA update, and stream updates', () async {
      final bundledChatgpt = jsonEncode(
        _ruleDoc(platformId: 'chatgpt', version: 1),
      );
      final bundledClaude = jsonEncode(
        _ruleDoc(platformId: 'claude', version: 1),
      );
      final remoteChatgptV2 = jsonEncode(
        signRuleDocument(
          _ruleDoc(platformId: 'chatgpt', version: 2),
          testRulePrivateSeed,
        ),
      );
      final signedIndex = jsonEncode(
        signRuleDocument(
          _indexDoc([('chatgpt', 2), ('claude', 1)]),
          testRulePrivateSeed,
        ),
      );
      servedBodies['index.json'] = signedIndex;
      servedBodies['chatgpt.json'] = remoteChatgptV2;

      final now = DateTime.utc(2026, 12, 17, 12, 30);
      final cache = InMemoryRuleCache();
      final store = buildStore(
        bundled: {'chatgpt': bundledChatgpt, 'claude': bundledClaude},
        cache: cache,
        now: now,
      );
      addTearDown(store.dispose);

      // Before loadStatus, status is empty and unmodifiable.
      expect(store.status.versions, isEmpty);
      expect(store.status.lastCheckedAt, isNull);
      expect(
        () => store.status.versions['chatgpt'] = 99,
        throwsUnsupportedError,
      );

      // watchStatus hydrates bundled rules immediately and emits updates on OTA.
      final emitted = <RuleStoreStatus>[];
      final sub = store.watchStatus().listen(emitted.add);
      addTearDown(sub.cancel);
      await pumpEventQueue();

      expect(emitted.first.versions, {'chatgpt': 1, 'claude': 1});
      expect(emitted.first.lastCheckedAt, isNull);

      await store.checkForUpdates();
      await pumpEventQueue();

      expect(store.status.versions, {'chatgpt': 2, 'claude': 1});
      expect(store.status.lastCheckedAt, now);
      expect(emitted.last, store.status);

      // Fresh RuleStore backed by the same cache hydrates persisted state.
      final reloaded = buildStore(
        bundled: {'chatgpt': bundledChatgpt, 'claude': bundledClaude},
        cache: cache,
        now: now,
      );
      addTearDown(reloaded.dispose);
      final loadedStatus = await reloaded.loadStatus();
      expect(loadedStatus.versions, {'chatgpt': 2, 'claude': 1});
      expect(loadedStatus.lastCheckedAt, now);
    });

    test('coalesces concurrent checkForUpdates calls into one fetch', () async {
      final bundledV1 = jsonEncode(_ruleDoc(platformId: 'chatgpt', version: 1));
      final remoteV2 = jsonEncode(
        signRuleDocument(
          _ruleDoc(platformId: 'chatgpt', version: 2),
          testRulePrivateSeed,
        ),
      );
      servedBodies['index.json'] = jsonEncode(
        signRuleDocument(_indexDoc([('chatgpt', 2)]), testRulePrivateSeed),
      );
      servedBodies['chatgpt.json'] = remoteV2;

      final store = buildStore(bundled: {'chatgpt': bundledV1});
      addTearDown(store.dispose);

      final reports = await Future.wait([
        store.checkForUpdates(),
        store.checkForUpdates(),
        store.checkForUpdates(),
      ]);
      expect(indexRequests, 1);
      expect(
        reports.every((r) => r.updatedPlatforms.contains('chatgpt')),
        isTrue,
      );
    });

    test(
      'handles offline errors without crashing and preserves bundled status',
      () async {
        final bundledV1 = jsonEncode(
          _ruleDoc(platformId: 'chatgpt', version: 1),
        );
        final store = RuleStore(
          verifier: RuleVerifier(publicKeyBase64: testRulePublicKeyBase64),
          bundleLoader: _MapBundleLoader({'chatgpt': bundledV1}),
          remoteFetcher: _ThrowingRemoteRuleFetcher(),
          clock: FixedClock(DateTime.utc(2026, 12, 17, 10)),
          appVersion: '0.1.0',
        );
        addTearDown(store.dispose);

        final before = await store.loadStatus();
        expect(before.versions, {'chatgpt': 1});
        expect(before.lastCheckedAt, isNull);

        final report = await store.checkForUpdates();
        expect(report.skippedReason, 'network_error');
        expect(store.status.versions, {'chatgpt': 1});
        expect(store.status.lastCheckedAt, isNull);
      },
    );

    test('appVersion 0.1.0 accepts 0.1.0 rules and rejects 0.2.0 rules', () {
      final store = RuleStore(
        verifier: RuleVerifier(publicKeyBase64: testRulePublicKeyBase64),
        bundleLoader: _MapBundleLoader(const {}),
        clock: FixedClock(DateTime.utc(2026, 12, 17, 10)),
        appVersion: '0.1.0',
      );
      addTearDown(store.dispose);

      final okRule = jsonEncode(
        signRuleDocument(
          _ruleDoc(platformId: 'chatgpt', version: 1, minAppVersion: '0.1.0'),
          testRulePrivateSeed,
        ),
      );
      final tooNewRule = jsonEncode(
        signRuleDocument(
          _ruleDoc(platformId: 'chatgpt', version: 2, minAppVersion: '0.2.0'),
          testRulePrivateSeed,
        ),
      );

      expect(
        store.loadVerifiedRule(okRule, expectedPlatformId: 'chatgpt'),
        isNotNull,
      );
      expect(
        store.loadVerifiedRule(tooNewRule, expectedPlatformId: 'chatgpt'),
        isNull,
      );
    });

    test(
      'treats Supabase Storage HTTP 400 NoSuchBucket on index.json as up-to-date',
      () async {
        final store = RuleStore(
          verifier: RuleVerifier(publicKeyBase64: testRulePublicKeyBase64),
          bundleLoader: _MapBundleLoader(const {}),
          remoteFetcher: const _FixedResponseRemoteRuleFetcher(
            RuleHttpResponse(
              statusCode: HttpStatus.badRequest,
              body:
                  '{"statusCode":"404","error":"Bucket not found","code":"NoSuchBucket"}',
            ),
          ),
          clock: FixedClock(DateTime.utc(2026, 12, 18, 9)),
          appVersion: '0.2.0',
        );
        addTearDown(store.dispose);

        final report = await store.checkForUpdates(force: true);
        expect(report.notModified, isTrue);
        expect(report.skippedReason, isNull);
        expect(store.status.lastCheckedAt, DateTime.utc(2026, 12, 18, 9));
      },
    );
  });
}

class _FixedResponseRemoteRuleFetcher implements RemoteRuleFetcher {
  const _FixedResponseRemoteRuleFetcher(this.response);

  final RuleHttpResponse response;

  @override
  Future<RuleHttpResponse> fetch(String relativePath, {String? etag}) async =>
      response;
}

class _ThrowingRemoteRuleFetcher implements RemoteRuleFetcher {
  @override
  Future<RuleHttpResponse> fetch(String relativePath, {String? etag}) async {
    throw const SocketException('offline');
  }
}
