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
  });
}
