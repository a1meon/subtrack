import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/updater/multi_source_release_client.dart';
import 'package:subtrack/data/updater/multi_source_rule_bundle_fetcher.dart';
import 'package:subtrack/data/updater/safe_http_downloader.dart';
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

class _LocalPolicy extends UriSecurityPolicy {
  _LocalPolicy(this.port)
    : super(requireHttps: true, blockPrivateAddresses: true, resolveDns: false);

  final int port;

  @override
  void validateSynchronously(Uri uri) {
    if (uri.scheme == 'http' && uri.host == '127.0.0.1' && uri.port == port) {
      return;
    }
    super.validateSynchronously(uri);
  }
}

Map<String, Object?> _ruleDoc({
  required String platformId,
  required int version,
}) => {
  'schema': 1,
  'platformId': platformId,
  'version': version,
  'minAppVersion': '0.1.0',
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

String _doubleSignedRulesBundle({
  required int catalogVersion,
  required Map<String, int> ruleVersions,
  String? tamperInnerPlatform,
  bool wrongOuterKey = false,
}) {
  final platforms = [
    for (final entry in ruleVersions.entries)
      {
        'platformId': entry.key,
        'displayName': entry.key.toUpperCase(),
        'monogram': entry.key[0].toUpperCase(),
        'color': {'light': '#10A37F', 'dark': '#0E8F70'},
        // Matches V2 schema:2 output from scripts/publish-rules.sh.
        'category': 'ai_tools',
        'homepageUrl': 'https://${entry.key}.test',
        'supportsInAppRead': true,
        'readChannel': null,
        'ruleVersion': entry.value,
        'planPresets': [
          {
            'planName': 'Plus',
            'priceMinor': 2000,
            'currency': 'USD',
            'cycleUnit': 'month',
            'cycleCount': 1,
          },
        ],
      },
  ];
  final rules = <String, Object?>{};
  for (final entry in ruleVersions.entries) {
    final signedRule = signRuleDocument(
      _ruleDoc(platformId: entry.key, version: entry.value),
      entry.key == tamperInnerPlatform
          ? otherTestPrivateSeed
          : testRulePrivateSeed,
    );
    rules[entry.key] = signedRule;
  }
  final outer = <String, Object?>{
    'schema': 2,
    'catalogVersion': catalogVersion,
    'publishedAt': '2026-12-17T10:00:00Z',
    'platforms': platforms,
    'rules': rules,
  };
  return jsonEncode(
    signRuleDocument(
      outer,
      wrongOuterKey ? otherTestPrivateSeed : testRulePrivateSeed,
    ),
  );
}

void main() {
  group('RuleStore three-source rules-latest.json (schema: 2)', () {
    late HttpServer server;
    late Map<String, ({int status, String? body, String? etag})> routes;
    late List<String> requestedPaths;

    setUp(() async {
      routes = {};
      requestedPaths = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        requestedPaths.add(req.uri.path);
        final entry = routes[req.uri.path];
        if (entry == null) {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        if (entry.etag != null &&
            req.headers.value(HttpHeaders.ifNoneMatchHeader) == entry.etag) {
          req.response
            ..statusCode = HttpStatus.notModified
            ..headers.set(HttpHeaders.etagHeader, entry.etag!);
          await req.response.close();
          return;
        }
        req.response.statusCode = entry.status;
        if (entry.etag != null) {
          req.response.headers.set(HttpHeaders.etagHeader, entry.etag!);
        }
        if (entry.body != null) {
          req.response
            ..headers.contentType = ContentType.json
            ..write(entry.body);
        }
        await req.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
    });

    RuleStore buildStore({
      Map<String, String>? bundled,
      InMemoryRuleCache? cache,
      RemoteRuleFetcher? legacyFallback,
    }) {
      final p = server.port;
      final client = MultiSourceReleaseClient(
        downloader: SafeHttpDownloader(securityPolicy: _LocalPolicy(p)),
        endpoints: MultiSourceEndpoints(
          cnbBaseUrl: 'http://127.0.0.1:$p/cnb/latest/',
          giteeApiLatestUrl: 'http://127.0.0.1:$p/gitee/api/latest',
          giteeDownloadBaseUrl: 'http://127.0.0.1:$p/gitee/download/',
          githubBaseUrl: 'http://127.0.0.1:$p/github/latest/',
        ),
      );
      return RuleStore(
        verifier: RuleVerifier(publicKeyBase64: testRulePublicKeyBase64),
        bundleLoader: _MapBundleLoader(
          bundled ??
              {
                'chatgpt': jsonEncode(
                  _ruleDoc(platformId: 'chatgpt', version: 1),
                ),
                'claude': jsonEncode(
                  _ruleDoc(platformId: 'claude', version: 1),
                ),
              },
        ),
        cache: cache,
        bundleFetcher: MultiSourceRuleBundleFetcher(client),
        remoteFetcher: legacyFallback,
        clock: FixedClock(DateTime.utc(2026, 12, 17, 10)),
        appVersion: '0.1.0',
      );
    }

    test(
      'updates double-signed rules-latest.json from P1 CNB and caches catalog',
      () async {
        routes['/cnb/latest/rules-latest.json'] = (
          status: HttpStatus.ok,
          body: _doubleSignedRulesBundle(
            catalogVersion: 2,
            ruleVersions: const {'chatgpt': 2, 'claude': 3},
          ),
          etag: '"rules-v2"',
        );

        final store = buildStore();
        final report = await store.checkForUpdates();

        expect(report.updatedPlatforms, containsAll(['chatgpt', 'claude']));
        expect(report.rejectedPlatforms, isEmpty);
        expect((await store.getRule('chatgpt'))?.version, 2);
        expect((await store.getRule('claude'))?.version, 3);

        final catalog = await store.loadVerifiedCatalog();
        expect(catalog, hasLength(2));

        // Force check sends ETag -> 304 Not Modified.
        final notMod = await store.checkForUpdates(force: true);
        expect(notMod.notModified, isTrue);
      },
    );

    test(
      'falls back P1 tampered -> P2 unsafe tag -> P3 GitHub valid bundle',
      () async {
        routes['/cnb/latest/rules-latest.json'] = (
          status: HttpStatus.ok,
          body: _doubleSignedRulesBundle(
            catalogVersion: 2,
            ruleVersions: const {'chatgpt': 2},
            wrongOuterKey: true,
          ),
          etag: null,
        );
        routes['/gitee/api/latest'] = (
          status: HttpStatus.ok,
          body: jsonEncode({'tag_name': '../traversal'}),
          etag: null,
        );
        routes['/github/latest/rules-latest.json'] = (
          status: HttpStatus.ok,
          body: _doubleSignedRulesBundle(
            catalogVersion: 2,
            ruleVersions: const {'chatgpt': 2},
          ),
          etag: null,
        );

        final store = buildStore();
        final report = await store.checkForUpdates();

        expect(report.updatedPlatforms, ['chatgpt']);
        expect(report.rejectedPlatforms, isEmpty);
        expect((await store.getRule('chatgpt'))?.version, 2);
        expect(requestedPaths, [
          '/cnb/latest/rules-latest.json',
          '/gitee/api/latest',
          '/github/latest/rules-latest.json',
        ]);
      },
    );

    test(
      'rejects tampered inner rule while accepting valid sibling rules',
      () async {
        routes['/cnb/latest/rules-latest.json'] = (
          status: HttpStatus.ok,
          body: _doubleSignedRulesBundle(
            catalogVersion: 2,
            ruleVersions: const {'chatgpt': 2, 'claude': 2},
            tamperInnerPlatform: 'claude',
          ),
          etag: null,
        );

        final store = buildStore();
        final report = await store.checkForUpdates();

        expect(report.updatedPlatforms, ['chatgpt']);
        expect(report.rejectedPlatforms, ['claude']);
        expect((await store.getRule('chatgpt'))?.version, 2);
        expect((await store.getRule('claude'))?.version, 1);
      },
    );

    test(
      'enforces anti-rollback on catalogVersion and inner rule version',
      () async {
        final cache = InMemoryRuleCache();
        routes['/cnb/latest/rules-latest.json'] = (
          status: HttpStatus.ok,
          body: _doubleSignedRulesBundle(
            catalogVersion: 5,
            ruleVersions: const {'chatgpt': 4},
          ),
          etag: null,
        );

        final store = buildStore(cache: cache);
        final first = await store.checkForUpdates(force: true);
        expect(first.updatedPlatforms, ['chatgpt']);
        expect((await store.getRule('chatgpt'))?.version, 4);

        // Replay older catalogVersion 3 on all mirrors -> rejected as indexRejected.
        final olderBundle = _doubleSignedRulesBundle(
          catalogVersion: 3,
          ruleVersions: const {'chatgpt': 2},
        );
        routes['/cnb/latest/rules-latest.json'] = (
          status: HttpStatus.ok,
          body: olderBundle,
          etag: null,
        );
        routes['/gitee/api/latest'] = (
          status: HttpStatus.ok,
          body: jsonEncode({'tag_name': 'v0.1.0'}),
          etag: null,
        );
        routes['/gitee/download/v0.1.0/rules-latest.json'] = (
          status: HttpStatus.ok,
          body: olderBundle,
          etag: null,
        );
        routes['/github/latest/rules-latest.json'] = (
          status: HttpStatus.ok,
          body: olderBundle,
          etag: null,
        );

        final rollback = await store.checkForUpdates(force: true);
        expect(rollback.indexRejected, isTrue);
        expect((await store.getRule('chatgpt'))?.version, 4);

        // Newer catalogVersion 6 trying to downgrade chatgpt from v4 -> v3 is rejected.
        routes['/cnb/latest/rules-latest.json'] = (
          status: HttpStatus.ok,
          body: _doubleSignedRulesBundle(
            catalogVersion: 6,
            ruleVersions: const {'chatgpt': 3},
          ),
          etag: null,
        );
        final ruleDowngrade = await store.checkForUpdates(force: true);
        expect(ruleDowngrade.rejectedPlatforms, ['chatgpt']);
        expect((await store.getRule('chatgpt'))?.version, 4);
      },
    );
  });
}
