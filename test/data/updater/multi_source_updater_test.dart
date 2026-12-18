import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/repositories/app_update_models.dart';
import 'package:subtrack/data/repositories/app_update_state.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_device_settings_store.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_multi_source_updater.dart';
import 'package:subtrack/data/updater/multi_source_release_client.dart';
import 'package:subtrack/data/updater/multi_source_updater_service.dart';
import 'package:subtrack/data/updater/safe_http_downloader.dart';
import 'package:subtrack/data/updater/updater_platform_bridge.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/reader/rule_store.dart';
import 'package:subtrack/reader/rule_verifier.dart';
import 'package:subtrack/shared/sha256.dart';

import '../../../tool/ed25519_signer.dart';
import '../../reader/test_keys.dart';

class _TestLocalPolicy extends UriSecurityPolicy {
  _TestLocalPolicy(this.port)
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

class _FakePlatformBridge implements UpdaterPlatformBridge {
  _FakePlatformBridge({required this.platform, this.cacheDirPath});

  @override
  final UpdaterTargetPlatform platform;
  final String? cacheDirPath;

  final List<String> openedInstallers = [];
  final List<Uri> openedUrls = [];
  bool quitCalled = false;

  @override
  Future<String?> getUpdateCacheDir() async => cacheDirPath;

  @override
  Future<bool> openInstaller(String filePath) async {
    openedInstallers.add(filePath);
    return true;
  }

  @override
  Future<bool> quitForInstall() async {
    quitCalled = true;
    return true;
  }

  @override
  Future<bool> openExternalUpdatePage(Uri url) async {
    openedUrls.add(url);
    return true;
  }
}

Map<String, Object?> _buildManifest({
  required int port,
  String version = '0.2.0',
  int buildNumber = 2,
  String minSupportedVersion = '0.1.0',
  String filename = 'SubTrack-0.2.0-macos-arm64.dmg',
  required String dmgSha256,
  required int dmgSize,
  String? iosTestflightUrl = 'https://testflight.apple.com/join/SUBTRACK',
  String? iosAppStoreUrl,
  bool useLegacyAliases = false,
}) {
  final urls = <String, Object?>{
    'cnb': 'http://127.0.0.1:$port/cnb/downloads/$filename',
    'gitee': 'http://127.0.0.1:$port/gitee/downloads/v$version/$filename',
    'github': 'http://127.0.0.1:$port/github/downloads/$filename',
  };
  return <String, Object?>{
    'schema': 1,
    'version': version,
    'buildNumber': buildNumber,
    'tag': 'v$version',
    'publishedAt': '2026-12-17T10:00:00Z',
    'minSupportedVersion': minSupportedVersion,
    'releaseNotes': '## SubTrack v$version\n\n- 更新说明',
    'mirrors': {
      'cnb': 'http://127.0.0.1:$port/cnb/downloads/{filename}',
      'gitee': 'http://127.0.0.1:$port/gitee/downloads/v$version/{filename}',
      'github': 'http://127.0.0.1:$port/github/downloads/{filename}',
    },
    'macos': <String, Object?>{
      'latestVersion': version,
      'latestBuild': buildNumber,
      'minSupportedVersion': minSupportedVersion,
      'releaseNotes': '## SubTrack v$version',
      'arch': 'arm64',
      'format': 'dmg',
      'filename': filename,
      if (useLegacyAliases) 'sizeBytes': dmgSize else 'size': dmgSize,
      'sha256': dmgSha256,
      if (useLegacyAliases) 'artifacts': urls else 'urls': urls,
    },
    'ios': <String, Object?>{
      'latestVersion': version,
      'latestBuild': buildNumber,
      'minSupportedVersion': minSupportedVersion,
      'releaseNotes': '## SubTrack iOS v$version',
      'testflightUrl': iosTestflightUrl,
      'appStoreUrl': ?iosAppStoreUrl,
    },
  };
}

void main() {
  group('MultiSourceUpdaterService (local three-source simulation)', () {
    late HttpServer server;
    late Map<
      String,
      ({int status, String? body, List<int>? bytes, String? redirect})
    >
    routes;
    late List<String> requestedPaths;
    late Directory tempCacheDir;

    final validDmgBytes = List<int>.generate(2048, (i) => (i * 13 + 7) & 0xff);
    final validDmgSha = sha256Hex(validDmgBytes);
    final tamperedDmgBytes = List<int>.generate(
      2048,
      (i) => (i * 19 + 3) & 0xff,
    );

    setUp(() async {
      routes = {};
      requestedPaths = [];
      tempCacheDir = await Directory.systemTemp.createTemp('subtrack-upd-');
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        requestedPaths.add(req.uri.path);
        final entry = routes[req.uri.path];
        if (entry == null) {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        if (entry.redirect != null) {
          req.response
            ..statusCode = entry.status
            ..headers.set(HttpHeaders.locationHeader, entry.redirect!);
          await req.response.close();
          return;
        }
        req.response.statusCode = entry.status;
        if (entry.bytes != null) {
          req.response
            ..contentLength = entry.bytes!.length
            ..add(entry.bytes!);
        } else if (entry.body != null) {
          req.response
            ..headers.contentType = ContentType.json
            ..write(entry.body);
        }
        await req.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
      if (await tempCacheDir.exists()) {
        await tempCacheDir.delete(recursive: true);
      }
    });

    MultiSourceUpdaterService makeService({
      UpdaterTargetPlatform platform = UpdaterTargetPlatform.macOS,
      String currentVersion = '0.1.0',
      int currentBuildNumber = 1,
      String? publicKeyBase64,
      InMemoryDeviceSettingsStore? settings,
      FixedClock? clock,
      _FakePlatformBridge? bridge,
    }) {
      final p = server.port;
      final client = MultiSourceReleaseClient(
        downloader: SafeHttpDownloader(securityPolicy: _TestLocalPolicy(p)),
        endpoints: MultiSourceEndpoints(
          cnbBaseUrl: 'http://127.0.0.1:$p/cnb/latest/',
          giteeApiLatestUrl: 'http://127.0.0.1:$p/gitee/api/latest',
          giteeDownloadBaseUrl: 'http://127.0.0.1:$p/gitee/download/',
          githubBaseUrl: 'http://127.0.0.1:$p/github/latest/',
        ),
      );
      return MultiSourceUpdaterService(
        releaseClient: client,
        manifestVerifier: RuleVerifier(
          publicKeyBase64: publicKeyBase64 ?? testRulePublicKeyBase64,
        ),
        settingsStore: settings ?? InMemoryDeviceSettingsStore(),
        clock: clock ?? FixedClock(DateTime.utc(2026, 12, 17, 12)),
        checkRules: ({bool force = false}) async => const RuleRefreshReport(),
        platformBridge:
            bridge ??
            _FakePlatformBridge(
              platform: platform,
              cacheDirPath: tempCacheDir.path,
            ),
        currentVersion: currentVersion,
        currentBuildNumber: currentBuildNumber,
        cacheDirectoryOverride: tempCacheDir,
      );
    }

    String signedManifest({
      String version = '0.2.0',
      int buildNumber = 2,
      String minSupportedVersion = '0.1.0',
      String? iosTestflightUrl = 'https://testflight.apple.com/join/SUBTRACK',
      bool useLegacyAliases = false,
      bool wrongKey = false,
    }) {
      final doc = _buildManifest(
        port: server.port,
        version: version,
        buildNumber: buildNumber,
        minSupportedVersion: minSupportedVersion,
        dmgSha256: validDmgSha,
        dmgSize: validDmgBytes.length,
        iosTestflightUrl: iosTestflightUrl,
        useLegacyAliases: useLegacyAliases,
      );
      return jsonEncode(
        signRuleDocument(
          doc,
          wrongKey ? otherTestPrivateSeed : testRulePrivateSeed,
        ),
      );
    }

    test('P1 CNB succeeds directly (including 302 CDN redirect)', () async {
      routes['/cnb/latest/latest.json'] = (
        status: HttpStatus.found,
        body: null,
        bytes: null,
        redirect: '/cdn/latest.json',
      );
      routes['/cdn/latest.json'] = (
        status: HttpStatus.ok,
        body: signedManifest(),
        bytes: null,
        redirect: null,
      );

      final updater = makeService();
      addTearDown(updater.dispose);

      final result = await updater.checkAppUpdate();
      expect(result, isA<AppUpdateAvailable>());
      final available = result as AppUpdateAvailable;
      expect(available.release.source, UpdateSource.cnb);
      expect(available.release.version, '0.2.0');
      expect(available.release.sha256, validDmgSha);
      expect(updater.currentState, isA<AppUpdateStateAvailable>());
      expect(requestedPaths, ['/cnb/latest/latest.json', '/cdn/latest.json']);
    });

    test(
      'P1 fails -> P2 Gitee two-step (tag_name -> download) succeeds',
      () async {
        routes['/cnb/latest/latest.json'] = (
          status: HttpStatus.serviceUnavailable,
          body: 'unavailable',
          bytes: null,
          redirect: null,
        );
        routes['/gitee/api/latest'] = (
          status: HttpStatus.ok,
          body: jsonEncode({'tag_name': 'v0.2.0'}),
          bytes: null,
          redirect: null,
        );
        routes['/gitee/download/v0.2.0/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(useLegacyAliases: true),
          bytes: null,
          redirect: null,
        );

        final updater = makeService();
        addTearDown(updater.dispose);

        final result = await updater.checkAppUpdate();
        expect(result, isA<AppUpdateAvailable>());
        final available = result as AppUpdateAvailable;
        expect(available.release.source, UpdateSource.gitee);
        expect(available.release.sizeBytes, validDmgBytes.length);
        expect(requestedPaths, [
          '/cnb/latest/latest.json',
          '/gitee/api/latest',
          '/gitee/download/v0.2.0/latest.json',
        ]);
      },
    );

    test('P2 Gitee malicious tag_name (../ traversal) is blocked -> falls back to P3 GitHub', () async {
      routes['/cnb/latest/latest.json'] = (
        status: HttpStatus.notFound,
        body: null,
        bytes: null,
        redirect: null,
      );
      routes['/gitee/api/latest'] = (
        status: HttpStatus.ok,
        body: jsonEncode({'tag_name': '../../evil/tag'}),
        bytes: null,
        redirect: null,
      );
      routes['/github/latest/latest.json'] = (
        status: HttpStatus.ok,
        body: signedManifest(),
        bytes: null,
        redirect: null,
      );

      final updater = makeService();
      addTearDown(updater.dispose);

      final result = await updater.checkAppUpdate();
      expect(result, isA<AppUpdateAvailable>());
      expect(
        (result as AppUpdateAvailable).release.source,
        UpdateSource.github,
      );
      expect(
        requestedPaths.any((p) => p.contains('evil')),
        isFalse,
        reason: 'Unsafe Gitee tag_name must never be requested',
      );
    });

    test(
      'all 3 mirrors fail -> enters redacted error state gracefully',
      () async {
        routes['/cnb/latest/latest.json'] = (
          status: HttpStatus.internalServerError,
          body: null,
          bytes: null,
          redirect: null,
        );
        routes['/gitee/api/latest'] = (
          status: HttpStatus.badGateway,
          body: null,
          bytes: null,
          redirect: null,
        );
        routes['/github/latest/latest.json'] = (
          status: HttpStatus.serviceUnavailable,
          body: null,
          bytes: null,
          redirect: null,
        );

        final updater = makeService();
        addTearDown(updater.dispose);

        final result = await updater.checkAppUpdate();
        expect(result, isA<AppUpdateCheckFailed>());
        expect(
          (result as AppUpdateCheckFailed).kind,
          AppUpdateErrorKind.allSourcesFailed,
        );
        expect(updater.currentState, isA<AppUpdateError>());
      },
    );

    test(
      'rejects tampered manifest signature and falls back to valid mirror',
      () async {
        final tamperedMap = signRuleDocument(
          _buildManifest(
            port: server.port,
            dmgSha256: validDmgSha,
            dmgSize: validDmgBytes.length,
          ),
          testRulePrivateSeed,
        );
        tamperedMap['releaseNotes'] = 'TAMPERED AFTER SIGNING';

        routes['/cnb/latest/latest.json'] = (
          status: HttpStatus.ok,
          body: jsonEncode(tamperedMap),
          bytes: null,
          redirect: null,
        );
        routes['/gitee/api/latest'] = (
          status: HttpStatus.ok,
          body: jsonEncode({'tag_name': 'v0.2.0'}),
          bytes: null,
          redirect: null,
        );
        routes['/gitee/download/v0.2.0/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(wrongKey: true),
          bytes: null,
          redirect: null,
        );
        routes['/github/latest/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(),
          bytes: null,
          redirect: null,
        );

        final updater = makeService();
        addTearDown(updater.dispose);

        final result = await updater.checkAppUpdate();
        expect(result, isA<AppUpdateAvailable>());
        expect(
          (result as AppUpdateAvailable).release.source,
          UpdateSource.github,
        );
      },
    );

    test(
      'missing APP_UPDATE_PUBLIC_KEY skips check without trusting remote',
      () async {
        routes['/cnb/latest/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(),
          bytes: null,
          redirect: null,
        );

        final updater = makeService(publicKeyBase64: '');
        addTearDown(updater.dispose);

        final result = await updater.checkAppUpdate();
        expect(result, isA<AppUpdateSkipped>());
        expect((result as AppUpdateSkipped).reason, 'missing_public_key');
        expect(requestedPaths, isEmpty);
      },
    );

    test(
      'enforces strict SemVer anti-downgrade and persisted high-water mark',
      () async {
        // 1) Older remote version is treated as up-to-date.
        routes['/cnb/latest/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(version: '0.1.0', buildNumber: 1),
          bytes: null,
          redirect: null,
        );
        final settings = InMemoryDeviceSettingsStore();
        final updater = makeService(
          currentVersion: '0.2.0',
          currentBuildNumber: 2,
          settings: settings,
        );
        addTearDown(updater.dispose);

        final upToDate = await updater.checkAppUpdate(force: true);
        expect(upToDate, isA<AppUpdateUpToDate>());
        expect(updater.currentState, isA<AppUpdateStateUpToDate>());

        // 2) Observe signed 0.4.0, then replay signed 0.3.0 -> rejected as rollback!
        routes['/cnb/latest/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(version: '0.4.0', buildNumber: 4),
          bytes: null,
          redirect: null,
        );
        final seenHigh = await updater.checkAppUpdate(force: true);
        expect(seenHigh, isA<AppUpdateAvailable>());

        routes['/cnb/latest/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(version: '0.3.0', buildNumber: 3),
          bytes: null,
          redirect: null,
        );
        routes['/gitee/api/latest'] = (
          status: HttpStatus.ok,
          body: jsonEncode({'tag_name': 'v0.3.0'}),
          bytes: null,
          redirect: null,
        );
        routes['/gitee/download/v0.3.0/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(version: '0.3.0', buildNumber: 3),
          bytes: null,
          redirect: null,
        );
        routes['/github/latest/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(version: '0.3.0', buildNumber: 3),
          bytes: null,
          redirect: null,
        );

        final rollbackAttempt = await updater.checkAppUpdate(force: true);
        expect(rollbackAttempt, isA<AppUpdateCheckFailed>());
        expect(
          (rollbackAttempt as AppUpdateCheckFailed).kind,
          AppUpdateErrorKind.verificationFailed,
        );
      },
    );

    test('dismissVersion silences non-mandatory auto checks but not force/higher/mandatory', () async {
      final settings = InMemoryDeviceSettingsStore();
      final clock = FixedClock(DateTime.utc(2026, 12, 17, 12));
      routes['/cnb/latest/latest.json'] = (
        status: HttpStatus.ok,
        body: signedManifest(version: '0.2.0', minSupportedVersion: '0.1.0'),
        bytes: null,
        redirect: null,
      );

      final updater = makeService(settings: settings, clock: clock);
      addTearDown(updater.dispose);

      final first = await updater.checkAppUpdate();
      expect((first as AppUpdateAvailable).isDismissed, isFalse);

      await updater.dismissVersion('0.2.0');
      expect(updater.dismissedVersion, '0.2.0');
      expect(
        (updater.currentState as AppUpdateStateAvailable).isDismissed,
        isTrue,
      );

      // Next automatic check (>24h later): stays dismissed for 0.2.0.
      final nextDayUpdater = makeService(
        settings: settings,
        clock: FixedClock(DateTime.utc(2026, 12, 19, 12)),
      );
      addTearDown(nextDayUpdater.dispose);

      final autoCheck = await nextDayUpdater.checkAppUpdate();
      expect((autoCheck as AppUpdateAvailable).isDismissed, isTrue);

      // Manual force check still shows prompt (isDismissed == false).
      final manualCheck = await nextDayUpdater.checkAppUpdate(force: true);
      expect((manualCheck as AppUpdateAvailable).isDismissed, isFalse);

      // Higher version 0.3.0 is NOT dismissed.
      routes['/cnb/latest/latest.json'] = (
        status: HttpStatus.ok,
        body: signedManifest(version: '0.3.0', buildNumber: 3),
        bytes: null,
        redirect: null,
      );
      final newerCheck = await nextDayUpdater.checkAppUpdate(force: true);
      expect((newerCheck as AppUpdateAvailable).isDismissed, isFalse);

      // Mandatory update (minSupportedVersion > currentVersion) cannot be dismissed.
      routes['/cnb/latest/latest.json'] = (
        status: HttpStatus.ok,
        body: signedManifest(
          version: '0.4.0',
          buildNumber: 4,
          minSupportedVersion: '0.2.0',
        ),
        bytes: null,
        redirect: null,
      );
      final forceCheck = await nextDayUpdater.checkAppUpdate(force: true);
      expect((forceCheck as AppUpdateAvailable).isForceUpdate, isTrue);
      await nextDayUpdater.dismissVersion('0.4.0');
      expect(
        (nextDayUpdater.currentState as AppUpdateStateAvailable).isDismissed,
        isFalse,
      );
    });

    test('macOS download streams progress, verifies SHA-256, and mounts via bridge', () async {
      routes['/cnb/latest/latest.json'] = (
        status: HttpStatus.ok,
        body: signedManifest(),
        bytes: null,
        redirect: null,
      );
      routes['/cnb/downloads/SubTrack-0.2.0-macos-arm64.dmg'] = (
        status: HttpStatus.found,
        body: null,
        bytes: null,
        redirect: '/cdn/SubTrack-0.2.0-macos-arm64.dmg',
      );
      routes['/cdn/SubTrack-0.2.0-macos-arm64.dmg'] = (
        status: HttpStatus.ok,
        body: null,
        bytes: validDmgBytes,
        redirect: null,
      );

      final bridge = _FakePlatformBridge(
        platform: UpdaterTargetPlatform.macOS,
        cacheDirPath: tempCacheDir.path,
      );
      final updater = makeService(bridge: bridge);
      addTearDown(updater.dispose);

      final states = <AppUpdateState>[];
      final sub = updater.watchState().listen(states.add);
      addTearDown(sub.cancel);

      final check = await updater.checkAppUpdate() as AppUpdateAvailable;
      final path = await updater.downloadUpdate(check.release);

      expect(path, isNotNull);
      expect(await File(path!).exists(), isTrue);
      expect(updater.currentState, isA<AppUpdateReadyToInstall>());
      expect(states.any((s) => s is AppUpdateDownloading), isTrue);
      expect(states.any((s) => s is AppUpdateVerifying), isTrue);

      // Opening verified installer delegates to platform bridge.
      expect(await updater.openInstaller(path), isTrue);
      expect(bridge.openedInstallers, [path]);

      // TOCTOU defense: tamper with file on disk after download -> refused & deleted!
      await File(path).writeAsBytes(tamperedDmgBytes);
      expect(await updater.openInstaller(path), isFalse);
      expect(await File(path).exists(), isFalse);
      expect(
        (updater.currentState as AppUpdateError).kind,
        AppUpdateErrorKind.hashMismatch,
      );
    });

    test(
      'SHA-256 mismatch deletes temp file immediately and falls back or errors',
      () async {
        routes['/cnb/latest/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(),
          bytes: null,
          redirect: null,
        );
        // All 3 mirrors serve tampered installer bytes!
        routes['/cnb/downloads/SubTrack-0.2.0-macos-arm64.dmg'] = (
          status: HttpStatus.ok,
          body: null,
          bytes: tamperedDmgBytes,
          redirect: null,
        );
        routes['/gitee/downloads/v0.2.0/SubTrack-0.2.0-macos-arm64.dmg'] = (
          status: HttpStatus.ok,
          body: null,
          bytes: tamperedDmgBytes,
          redirect: null,
        );
        routes['/github/downloads/SubTrack-0.2.0-macos-arm64.dmg'] = (
          status: HttpStatus.ok,
          body: null,
          bytes: tamperedDmgBytes,
          redirect: null,
        );

        final bridge = _FakePlatformBridge(
          platform: UpdaterTargetPlatform.macOS,
          cacheDirPath: tempCacheDir.path,
        );
        final updater = makeService(bridge: bridge);
        addTearDown(updater.dispose);

        final check = await updater.checkAppUpdate() as AppUpdateAvailable;
        final path = await updater.downloadUpdate(check.release);

        expect(path, isNull);
        expect(updater.currentState, isA<AppUpdateError>());
        expect(
          (updater.currentState as AppUpdateError).kind,
          AppUpdateErrorKind.hashMismatch,
        );
        expect(tempCacheDir.listSync(), isEmpty);
        expect(bridge.openedInstallers, isEmpty);
      },
    );

    test(
      'iOS enforces read-only sandbox (no download, Apple-only external URLs)',
      () async {
        routes['/cnb/latest/latest.json'] = (
          status: HttpStatus.ok,
          body: signedManifest(),
          bytes: null,
          redirect: null,
        );

        final bridge = _FakePlatformBridge(platform: UpdaterTargetPlatform.iOS);
        final updater = makeService(
          platform: UpdaterTargetPlatform.iOS,
          bridge: bridge,
        );
        addTearDown(updater.dispose);

        final check = await updater.checkAppUpdate() as AppUpdateAvailable;
        expect(
          check.release.externalUpdateUrl,
          Uri.parse('https://testflight.apple.com/join/SUBTRACK'),
        );

        // Refuses binary download on iOS.
        expect(await updater.downloadUpdate(check.release), isNull);
        expect(
          (updater.currentState as AppUpdateError).kind,
          AppUpdateErrorKind.unsupportedPlatform,
        );

        // Allows testflight.apple.com, blocks github.com on iOS.
        expect(
          await updater.openExternalUpdatePage(
            check.release.externalUpdateUrl!,
          ),
          isTrue,
        );
        expect(
          await updater.openExternalUpdatePage(
            Uri.parse(
              'https://github.com/a1meon/subtrack-releases/releases/latest',
            ),
          ),
          isFalse,
        );
        expect(bridge.openedUrls, [check.release.externalUpdateUrl]);
      },
    );

    test('respects 24h check throttle unless force: true', () async {
      routes['/cnb/latest/latest.json'] = (
        status: HttpStatus.ok,
        body: signedManifest(version: '0.1.0', buildNumber: 1),
        bytes: null,
        redirect: null,
      );

      final updater = makeService();
      addTearDown(updater.dispose);

      expect(await updater.checkAppUpdate(), isA<AppUpdateUpToDate>());
      expect(requestedPaths, hasLength(1));

      final skipped = await updater.checkAppUpdate();
      expect(skipped, isA<AppUpdateSkipped>());
      expect((skipped as AppUpdateSkipped).reason, 'within_check_interval');
      expect(requestedPaths, hasLength(1));

      expect(
        await updater.checkAppUpdate(force: true),
        isA<AppUpdateUpToDate>(),
      );
      expect(requestedPaths, hasLength(2));
    });
  });

  group('InMemoryMultiSourceUpdater', () {
    test(
      'supports fake-data available flow, dismissVersion, and download',
      () async {
        final updater = InMemoryMultiSourceUpdater(
          clock: FixedClock(DateTime.utc(2026, 12, 17, 12)),
          outcome: FakeUpdateOutcome.available,
          stepLatency: Duration.zero,
        );
        addTearDown(updater.dispose);

        final result = await updater.checkAppUpdate() as AppUpdateAvailable;
        expect(result.release.version, '0.2.0');
        await updater.dismissVersion('0.2.0');
        expect(updater.dismissedVersion, '0.2.0');

        final path = await updater.downloadUpdate(result.release);
        expect(path, isNotNull);
        expect(updater.currentState, isA<AppUpdateReadyToInstall>());
        expect(await updater.openInstaller(path!), isTrue);
        expect(updater.installerOpened, isTrue);
        await updater.quitForInstall();
        expect(updater.quitRequested, isTrue);
      },
    );
  });
}
