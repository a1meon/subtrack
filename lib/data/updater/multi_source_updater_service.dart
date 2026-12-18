import 'dart:async';
import 'dart:io' show Directory, File;

import 'package:updater_platform/updater_platform.dart';

import '../../app/env.dart';
import '../../domain/services/clock.dart';
import '../../reader/rule_store.dart';
import '../../reader/rule_verifier.dart';
import '../../shared/app_logger.dart';
import '../../shared/log_redactor.dart';
import '../../shared/semver.dart';
import '../../shared/sha256.dart';
import '../repositories/app_update_models.dart';
import '../repositories/app_update_state.dart';
import '../repositories/device_settings_store.dart';
import '../repositories/multi_source_updater.dart';
import 'app_update_manifest.dart';
import 'multi_source_release_client.dart';
import 'safe_http_downloader.dart';
import 'updater_platform_bridge.dart';

/// Production implementation of [MultiSourceUpdater]
/// (docs/architecture.md §11.2, §13.2).
///
/// Security invariants:
/// - `latest.json` MUST pass Ed25519 signature verification under
///   `APP_UPDATE_PUBLIC_KEY`; missing/invalid key or signature is never trusted.
/// - Strict SemVer + build-number comparison plus persisted anti-rollback
///   high-water mark prevents replay of older signed manifests.
/// - All network hops enforce HTTPS + SSRF private/loopback blocking across
///   `301`/`302`/`303`/`307`/`308` redirects.
/// - macOS `.dmg` downloads stream to a `.part` file in `subtrack-updates/`,
///   verify SHA-256 (constant-time), delete on mismatch, and re-verify SHA-256
///   before delegating to `NSWorkspace.shared.open`.
/// - iOS refuses binary download and enforces the Apple-only URL allowlist
///   (`testflight.apple.com` / `apps.apple.com`).
class MultiSourceUpdaterService implements MultiSourceUpdater {
  MultiSourceUpdaterService({
    required MultiSourceReleaseClient releaseClient,
    required RuleVerifier manifestVerifier,
    required this._settingsStore,
    required this._clock,
    required this._checkRules,
    UpdaterPlatformBridge? platformBridge,
    this.currentVersion = AppEnv.appVersion,
    this.currentBuildNumber = AppEnv.appBuildNumber,
    this.checkInterval = const Duration(hours: 24),
    this._cacheDirectoryOverride,
  }) : _releaseClient = releaseClient,
       _manifestVerifier = manifestVerifier,
       _manifestParser = AppUpdateManifestParser(
         verifier: manifestVerifier,
         urlSecurityPolicy: releaseClient.downloader.securityPolicy,
       ),
       _platformBridge = platformBridge ?? const PluginUpdaterPlatformBridge();

  static const String _metaSettingsKey = 'app_update_meta';

  final MultiSourceReleaseClient _releaseClient;
  final RuleVerifier _manifestVerifier;
  final AppUpdateManifestParser _manifestParser;
  final DeviceSettingsStore _settingsStore;
  final Clock _clock;
  final Future<RuleRefreshReport> Function({bool force}) _checkRules;
  final UpdaterPlatformBridge _platformBridge;
  final String currentVersion;
  final int currentBuildNumber;
  final Duration checkInterval;
  final Directory? _cacheDirectoryOverride;

  final StreamController<AppUpdateState> _stateController =
      StreamController<AppUpdateState>.broadcast();
  final StreamController<String?> _dismissedController =
      StreamController<String?>.broadcast();

  AppUpdateState _state = const AppUpdateState.idle();
  DateTime? _lastCheckedAt;
  String? _dismissedVersion;
  bool _hydrated = false;
  bool _disposed = false;

  Future<AppUpdateCheckResult>? _inFlightCheck;
  Future<String?>? _inFlightDownload;
  DownloadCancellationToken? _activeCancelToken;

  /// Verified installer paths mapped to their expected lowercase SHA-256 hex,
  /// enabling TOCTOU re-verification right before [openInstaller].
  final Map<String, String> _verifiedInstallers = {};

  @override
  AppUpdateState get currentState => _state;

  @override
  String? get dismissedVersion => _dismissedVersion;

  @override
  Stream<AppUpdateState> watchState() async* {
    await _hydrateMeta();
    yield _state;
    if (!_disposed) {
      yield* _stateController.stream;
    }
  }

  @override
  Stream<String?> watchDismissedVersion() async* {
    await _hydrateMeta();
    yield _dismissedVersion;
    if (!_disposed) {
      yield* _dismissedController.stream;
    }
  }

  @override
  Future<void> dismissVersion(String version) async {
    await _hydrateMeta();
    final parsed = SemVer.tryParse(version);
    if (parsed == null) return;
    final canonical = parsed.canonical;

    final current = _state;
    if (current is AppUpdateStateAvailable &&
        current.isForceUpdate &&
        current.release.version == canonical) {
      // Mandatory updates cannot be dismissed.
      return;
    }

    _dismissedVersion = canonical;
    await _writeMetaPatch({'dismissedVersion': canonical});
    _emitDismissed();

    if (current is AppUpdateStateAvailable &&
        !current.isForceUpdate &&
        current.release.version == canonical &&
        !current.isDismissed) {
      _setState(current.copyWith(isDismissed: true));
    }
  }

  @override
  Future<AppUpdateCheckResult> checkAppUpdate({bool force = false}) {
    final existing = _inFlightCheck;
    if (existing != null) return existing;
    final run = _runCheckAppUpdate(force: force);
    _inFlightCheck = run;
    return run.whenComplete(() {
      if (identical(_inFlightCheck, run)) {
        _inFlightCheck = null;
      }
    });
  }

  Future<AppUpdateCheckResult> _runCheckAppUpdate({required bool force}) async {
    await _hydrateMeta();

    if (!_manifestVerifier.hasValidPublicKey) {
      appLogger.i(
        'Skipping app update check: APP_UPDATE_PUBLIC_KEY is not configured',
      );
      return const AppUpdateSkipped(reason: 'missing_public_key');
    }

    if (!_releaseClient.endpoints.hasAnySource) {
      return const AppUpdateSkipped(reason: 'no_sources_configured');
    }

    final parsedCurrent = SemVer.tryParse(currentVersion);
    if (parsedCurrent == null) {
      const msg = 'Current application version is invalid';
      _setState(
        AppUpdateState.error(
          kind: AppUpdateErrorKind.unknown,
          message: msg,
          lastCheckedAt: _lastCheckedAt,
        ),
      );
      return const AppUpdateCheckFailed(
        kind: AppUpdateErrorKind.unknown,
        message: msg,
      );
    }

    final now = _clock.now().toUtc();
    final lastChecked = _lastCheckedAt;
    if (!force &&
        lastChecked != null &&
        now.difference(lastChecked) < checkInterval) {
      return const AppUpdateSkipped(reason: 'within_check_interval');
    }

    final meta = await _readMeta();
    final highestSeenVersion = _parseOptionalSemVer(
      meta?['highestSeenVersion'],
    );
    final highestSeenBuild = meta?['highestSeenBuild'] is int
        ? meta!['highestSeenBuild']! as int
        : 0;

    final previousState = _state;
    _setState(AppUpdateState.checking(lastCheckedAt: _lastCheckedAt));

    final fetchResult = await _releaseClient
        .fetchAssetWithFallback<AppUpdateRelease>(
          assetName: 'latest.json',
          maxBytes: 1024 * 1024,
          validate: (source, body, etag) {
            final parsed = _manifestParser.verifyAndParse(
              body,
              source: source,
              targetPlatform: _platformBridge.platform,
            );
            if (!parsed.isValid) {
              return SourcePayloadRejected<AppUpdateRelease>(
                parsed.errorDetail ?? 'Invalid latest.json',
                isVerificationFailure:
                    parsed.errorKind == ManifestParseErrorKind.signatureInvalid,
              );
            }
            final release = parsed.release!;
            final remoteSemVer = SemVer.parse(release.version);

            // Anti-rollback against replay of older signed manifests.
            if (highestSeenVersion != null &&
                SemVer.compareRelease(
                      aVersion: remoteSemVer,
                      aBuild: release.buildNumber,
                      bVersion: highestSeenVersion,
                      bBuild: highestSeenBuild,
                    ) <
                    0) {
              return SourcePayloadRejected<AppUpdateRelease>(
                'Manifest rollback detected: remote '
                '${release.version}+${release.buildNumber} is older than '
                'highest seen $highestSeenVersion+$highestSeenBuild',
                isVerificationFailure: true,
              );
            }

            return SourcePayloadAccepted<AppUpdateRelease>(release);
          },
        );

    switch (fetchResult) {
      case MultiSourceFetchNotModified<AppUpdateRelease>():
        _lastCheckedAt = now;
        await _writeMetaPatch({'lastCheckedAt': now.toIso8601String()});
        _setState(previousState);
        return AppUpdateUpToDate(
          currentVersion: parsedCurrent.canonical,
          source: fetchResult.source,
          checkedAt: now,
        );

      case MultiSourceFetchFailure<AppUpdateRelease>(
        :final hadVerificationFailure,
        :final hadNetworkOrHttpFailure,
        :final attemptedSources,
        :final allSourcesNotFound,
        :final summary,
      ):
        if (allSourcesNotFound && attemptedSources.isNotEmpty) {
          _lastCheckedAt = now;
          await _writeMetaPatch({'lastCheckedAt': now.toIso8601String()});
          final source = attemptedSources.first;
          _setState(
            AppUpdateState.upToDate(
              currentVersion: parsedCurrent.canonical,
              source: source,
              checkedAt: now,
            ),
          );
          return AppUpdateUpToDate(
            currentVersion: parsedCurrent.canonical,
            source: source,
            checkedAt: now,
          );
        }
        final kind = hadVerificationFailure && !hadNetworkOrHttpFailure
            ? AppUpdateErrorKind.verificationFailed
            : AppUpdateErrorKind.allSourcesFailed;
        final safeMsg = LogRedactor.redact(
          kind == AppUpdateErrorKind.verificationFailed
              ? '更新清单签名校验失败，已拒绝不受信任的更新源'
              : '所有更新源均不可用，请稍后重试',
        );
        appLogger.w('App update check failed: ${LogRedactor.redact(summary)}');
        _setState(
          AppUpdateState.error(
            kind: kind,
            message: safeMsg,
            lastCheckedAt: _lastCheckedAt,
          ),
        );
        return AppUpdateCheckFailed(kind: kind, message: safeMsg);

      case MultiSourceFetchSuccess<AppUpdateRelease>(
        :final source,
        :final value,
      ):
        final remoteSemVer = SemVer.parse(value.version);
        final metaPatch = <String, Object?>{
          'lastCheckedAt': now.toIso8601String(),
        };

        // Advance anti-rollback high-water mark whenever a higher verified
        // release is observed.
        final shouldRaiseHighWater =
            highestSeenVersion == null ||
            SemVer.compareRelease(
                  aVersion: remoteSemVer,
                  aBuild: value.buildNumber,
                  bVersion: highestSeenVersion,
                  bBuild: highestSeenBuild,
                ) >
                0;
        if (shouldRaiseHighWater) {
          metaPatch['highestSeenVersion'] = remoteSemVer.canonical;
          metaPatch['highestSeenBuild'] = value.buildNumber;
        }

        _lastCheckedAt = now;
        await _writeMetaPatch(metaPatch);

        final isNewer = SemVer.isNewerRelease(
          currentVersion: parsedCurrent,
          currentBuild: currentBuildNumber,
          remoteVersion: remoteSemVer,
          remoteBuild: value.buildNumber,
        );

        if (!isNewer) {
          _setState(
            AppUpdateState.upToDate(
              currentVersion: parsedCurrent.canonical,
              source: source,
              checkedAt: now,
            ),
          );
          return AppUpdateUpToDate(
            currentVersion: parsedCurrent.canonical,
            source: source,
            checkedAt: now,
          );
        }

        final isForce = value.isForceUpdateFor(parsedCurrent.canonical);
        final isDismissed = !force && !isForce && _isVersionDismissed(value);

        _setState(
          AppUpdateState.available(
            release: value,
            currentVersion: parsedCurrent.canonical,
            checkedAt: now,
            isForceUpdate: isForce,
            isDismissed: isDismissed,
          ),
        );
        return AppUpdateAvailable(
          release: value,
          currentVersion: parsedCurrent.canonical,
          checkedAt: now,
          isForceUpdate: isForce,
          isDismissed: isDismissed,
        );
    }
  }

  @override
  Future<RuleRefreshReport> checkRuleUpdates({bool force = false}) =>
      _checkRules(force: force);

  @override
  Future<String?> downloadUpdate(AppUpdateRelease release) {
    final existing = _inFlightDownload;
    if (existing != null) return existing;
    final run = _runDownloadUpdate(release);
    _inFlightDownload = run;
    return run.whenComplete(() {
      if (identical(_inFlightDownload, run)) {
        _inFlightDownload = null;
        _activeCancelToken = null;
      }
    });
  }

  Future<String?> _runDownloadUpdate(AppUpdateRelease release) async {
    if (_platformBridge.platform != UpdaterTargetPlatform.macOS) {
      const msg = '当前平台不支持应用内下载安装包，请通过官方渠道更新';
      _setState(
        AppUpdateState.error(
          kind: AppUpdateErrorKind.unsupportedPlatform,
          message: msg,
          lastCheckedAt: _lastCheckedAt,
          release: release,
        ),
      );
      return null;
    }

    final expectedSha = normalizeSha256Hex(release.sha256);
    final filename = release.filename;
    if (expectedSha == null ||
        filename == null ||
        !MultiSourceReleaseClient.isSafePathSegment(filename) ||
        !filename.toLowerCase().endsWith('.dmg')) {
      const msg = '更新包元数据缺少有效的校验信息';
      _setState(
        AppUpdateState.error(
          kind: AppUpdateErrorKind.invalidManifest,
          message: msg,
          lastCheckedAt: _lastCheckedAt,
          release: release,
        ),
      );
      return null;
    }

    final orderedMirrors = <MapEntry<UpdateSource, Uri>>[
      for (final source in UpdateSource.values)
        if (release.downloadUrls[source] case final uri?) MapEntry(source, uri),
    ];
    if (orderedMirrors.isEmpty) {
      const msg = '更新清单未包含可用的安全下载地址';
      _setState(
        AppUpdateState.error(
          kind: AppUpdateErrorKind.invalidManifest,
          message: msg,
          lastCheckedAt: _lastCheckedAt,
          release: release,
        ),
      );
      return null;
    }

    final cacheDir = await _resolveControlledCacheDir();
    final partFile = File('${cacheDir.path}/$filename.part');
    final finalFile = File('${cacheDir.path}/$filename');

    final cancelToken = DownloadCancellationToken();
    _activeCancelToken = cancelToken;

    var sawHashMismatch = false;
    var sawNetworkFailure = false;

    for (final entry in orderedMirrors) {
      if (cancelToken.isCancelled) break;
      final source = entry.key;
      final uri = entry.value;

      await _safeDelete(partFile);

      try {
        final result = await _releaseClient.downloader.downloadFile(
          uri,
          destinationPartFile: partFile,
          cancelToken: cancelToken,
          onProgress: (received, total) {
            final effectiveTotal = total ?? release.sizeBytes;
            final progress = (effectiveTotal != null && effectiveTotal > 0)
                ? (received / effectiveTotal).clamp(0.0, 1.0)
                : null;
            _setState(
              AppUpdateState.downloading(
                release: release,
                source: source,
                receivedBytes: received,
                totalBytes: effectiveTotal,
                progress: progress,
              ),
            );
          },
        );

        _setState(
          AppUpdateState.verifying(release: release, filePath: partFile.path),
        );

        if (!constantTimeDigestEquals(result.sha256Hex, expectedSha)) {
          sawHashMismatch = true;
          appLogger.w(
            'Installer SHA-256 mismatch from [${source.name}]: deleting '
            'tampered/corrupted temp file',
          );
          await _safeDelete(partFile);
          continue;
        }

        if (release.sizeBytes != null &&
            release.sizeBytes! > 0 &&
            result.bytesWritten != release.sizeBytes) {
          sawHashMismatch = true;
          appLogger.w(
            'Installer byte length mismatch from [${source.name}]: '
            'got ${result.bytesWritten}, expected ${release.sizeBytes}',
          );
          await _safeDelete(partFile);
          continue;
        }

        await _safeDelete(finalFile);
        await partFile.rename(finalFile.path);
        _verifiedInstallers[finalFile.path] = expectedSha;

        _setState(
          AppUpdateState.readyToInstall(
            release: release,
            filePath: finalFile.path,
            sha256: expectedSha,
          ),
        );
        return finalFile.path;
      } on SafeHttpException catch (e) {
        await _safeDelete(partFile);
        if (e.kind == SafeHttpErrorKind.cancelled) {
          _setState(
            AppUpdateState.available(
              release: release,
              currentVersion: currentVersion,
              checkedAt: _lastCheckedAt ?? _clock.now().toUtc(),
              isForceUpdate: release.isForceUpdateFor(currentVersion),
            ),
          );
          return null;
        }
        sawNetworkFailure = true;
        appLogger.w(
          'Installer download failed from [${source.name}]: '
          '${LogRedactor.redact(e.message)}',
        );
      }
    }

    if (cancelToken.isCancelled) {
      await _safeDelete(partFile);
      _setState(
        AppUpdateState.available(
          release: release,
          currentVersion: currentVersion,
          checkedAt: _lastCheckedAt ?? _clock.now().toUtc(),
          isForceUpdate: release.isForceUpdateFor(currentVersion),
        ),
      );
      return null;
    }

    final kind = sawHashMismatch && !sawNetworkFailure
        ? AppUpdateErrorKind.hashMismatch
        : (sawHashMismatch
              ? AppUpdateErrorKind.hashMismatch
              : AppUpdateErrorKind.downloadFailed);
    final message = kind == AppUpdateErrorKind.hashMismatch
        ? '安装包 SHA-256 校验失败，已自动删除异常文件'
        : '安装包下载失败，请检查网络后重试';

    _setState(
      AppUpdateState.error(
        kind: kind,
        message: message,
        lastCheckedAt: _lastCheckedAt,
        release: release,
      ),
    );
    return null;
  }

  @override
  Future<void> cancelDownload() async {
    _activeCancelToken?.cancel();
  }

  @override
  Future<bool> openInstaller(String filePath) async {
    if (_platformBridge.platform != UpdaterTargetPlatform.macOS) {
      return false;
    }
    final expectedSha = _verifiedInstallers[filePath];
    if (expectedSha == null) {
      appLogger.w('Refusing to open unverified installer path');
      return false;
    }
    final file = File(filePath);
    if (!await file.exists()) {
      _verifiedInstallers.remove(filePath);
      return false;
    }

    // Re-verify SHA-256 immediately prior to mounting to prevent TOCTOU swaps.
    final actualSha = await sha256FileHex(file);
    if (!constantTimeDigestEquals(actualSha, expectedSha)) {
      appLogger.w('Installer failed pre-open SHA-256 check; deleting file');
      _verifiedInstallers.remove(filePath);
      await _safeDelete(file);
      _setState(
        AppUpdateState.error(
          kind: AppUpdateErrorKind.hashMismatch,
          message: '安装包完整性复检失败，已自动删除异常文件',
          lastCheckedAt: _lastCheckedAt,
          release: _state.release,
        ),
      );
      return false;
    }

    final opened = await _platformBridge.openInstaller(filePath);
    if (!opened) {
      _setState(
        AppUpdateState.error(
          kind: AppUpdateErrorKind.installFailed,
          message: '无法打开安装包，请重试',
          lastCheckedAt: _lastCheckedAt,
          release: _state.release,
        ),
      );
    }
    return opened;
  }

  @override
  Future<void> quitForInstall() async {
    if (_platformBridge.platform != UpdaterTargetPlatform.macOS) return;
    await _platformBridge.quitForInstall();
  }

  @override
  Future<bool> openExternalUpdatePage(Uri url) async {
    final isMacOS = _platformBridge.platform == UpdaterTargetPlatform.macOS;
    if (!UpdaterPlatform.isAllowlistedExternalUrl(url, isMacOS: isMacOS)) {
      appLogger.w('Blocked non-allowlisted external update URL');
      return false;
    }
    return _platformBridge.openExternalUpdatePage(url);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _activeCancelToken?.cancel();
    unawaited(_stateController.close());
    unawaited(_dismissedController.close());
  }

  Future<Directory> _resolveControlledCacheDir() async {
    final override = _cacheDirectoryOverride;
    if (override != null) {
      await override.create(recursive: true);
      return override;
    }
    final nativeDir = await _platformBridge.getUpdateCacheDir();
    if (nativeDir != null && nativeDir.isNotEmpty) {
      final dir = Directory(nativeDir);
      await dir.create(recursive: true);
      return dir;
    }
    final fallback = Directory('${Directory.systemTemp.path}/subtrack-updates');
    await fallback.create(recursive: true);
    return fallback;
  }

  bool _isVersionDismissed(AppUpdateRelease release) {
    final dismissed = _dismissedVersion;
    if (dismissed == null) return false;
    final dismissedSemVer = SemVer.tryParse(dismissed);
    final releaseSemVer = SemVer.tryParse(release.version);
    if (dismissedSemVer == null || releaseSemVer == null) return false;
    return releaseSemVer.compareTo(dismissedSemVer) == 0;
  }

  Future<void> _hydrateMeta() async {
    if (_hydrated) return;
    _hydrated = true;
    final meta = await _readMeta();
    final rawLast = meta?['lastCheckedAt'];
    if (rawLast is String) {
      _lastCheckedAt = DateTime.tryParse(rawLast)?.toUtc();
      if (_state is AppUpdateIdle && _lastCheckedAt != null) {
        _state = AppUpdateState.idle(lastCheckedAt: _lastCheckedAt);
      }
    }
    final rawDismissed = meta?['dismissedVersion'];
    if (rawDismissed is String && SemVer.tryParse(rawDismissed) != null) {
      _dismissedVersion = SemVer.parse(rawDismissed).canonical;
    }
  }

  Future<Map<String, Object?>?> _readMeta() async {
    try {
      return await _settingsStore.watchJson(_metaSettingsKey).first;
    } on Object {
      return null;
    }
  }

  Future<void> _writeMetaPatch(Map<String, Object?> patch) async {
    final existing = await _readMeta();
    final merged = <String, Object?>{...?existing, ...patch};
    await _settingsStore.putJson(_metaSettingsKey, merged);
  }

  static SemVer? _parseOptionalSemVer(Object? raw) =>
      raw is String ? SemVer.tryParse(raw) : null;

  void _setState(AppUpdateState next) {
    _state = next;
    if (!_disposed && !_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  void _emitDismissed() {
    if (!_disposed && !_dismissedController.isClosed) {
      _dismissedController.add(_dismissedVersion);
    }
  }

  static Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on Object catch (e) {
      appLogger.w('Failed deleting temp file: ${LogRedactor.redact('$e')}');
    }
  }
}
