import 'dart:async';

import 'package:updater_platform/updater_platform.dart';

import '../../../domain/services/clock.dart';
import '../../../reader/rule_store.dart';
import '../../../shared/semver.dart';
import '../app_update_models.dart';
import '../app_update_state.dart';
import '../multi_source_updater.dart';

/// Demo outcomes for [InMemoryMultiSourceUpdater] in `SUBTRACK_FAKE_DATA=true`
/// mode (`--dart-define=UPDATE_DEMO=...`) and widget tests.
enum FakeUpdateOutcome { upToDate, available, forceUpdate, error }

/// In-memory fake [MultiSourceUpdater] for fake-data mode and frontend UI
/// development (never touches the network, filesystem, or native plugins).
class InMemoryMultiSourceUpdater implements MultiSourceUpdater {
  InMemoryMultiSourceUpdater({
    required Clock clock,
    this.outcome = FakeUpdateOutcome.upToDate,
    this.currentVersion = '0.1.0',
    this.isMacOS = true,
    this.stepLatency = const Duration(milliseconds: 80),
  }) : _clock = clock;

  final Clock _clock;
  final FakeUpdateOutcome outcome;
  final String currentVersion;
  final bool isMacOS;
  final Duration stepLatency;

  final StreamController<AppUpdateState> _stateController =
      StreamController<AppUpdateState>.broadcast();
  final StreamController<String?> _dismissedController =
      StreamController<String?>.broadcast();

  AppUpdateState _state = const AppUpdateState.idle();
  String? _dismissedVersion;
  bool _cancelled = false;
  bool _disposed = false;

  bool installerOpened = false;
  bool quitRequested = false;
  Uri? lastOpenedExternalUrl;

  @override
  AppUpdateState get currentState => _state;

  @override
  String? get dismissedVersion => _dismissedVersion;

  @override
  Stream<AppUpdateState> watchState() async* {
    yield _state;
    if (!_disposed) {
      yield* _stateController.stream;
    }
  }

  @override
  Stream<String?> watchDismissedVersion() async* {
    yield _dismissedVersion;
    if (!_disposed) {
      yield* _dismissedController.stream;
    }
  }

  @override
  Future<void> dismissVersion(String version) async {
    final parsed = SemVer.tryParse(version);
    if (parsed == null) return;
    final canonical = parsed.canonical;
    final current = _state;
    if (current is AppUpdateStateAvailable &&
        current.isForceUpdate &&
        current.release.version == canonical) {
      return;
    }
    _dismissedVersion = canonical;
    if (!_disposed && !_dismissedController.isClosed) {
      _dismissedController.add(_dismissedVersion);
    }
    if (current is AppUpdateStateAvailable &&
        !current.isForceUpdate &&
        current.release.version == canonical) {
      _emit(current.copyWith(isDismissed: true));
    }
  }

  @override
  Future<AppUpdateCheckResult> checkAppUpdate({bool force = false}) async {
    final now = _clock.now().toUtc();
    _emit(AppUpdateState.checking(lastCheckedAt: _state.lastCheckedAt));
    if (stepLatency > Duration.zero) {
      await Future<void>.delayed(stepLatency);
    }

    switch (outcome) {
      case FakeUpdateOutcome.upToDate:
        _emit(
          AppUpdateState.upToDate(
            currentVersion: currentVersion,
            source: UpdateSource.cnb,
            checkedAt: now,
          ),
        );
        return AppUpdateUpToDate(
          currentVersion: currentVersion,
          source: UpdateSource.cnb,
          checkedAt: now,
        );

      case FakeUpdateOutcome.available:
      case FakeUpdateOutcome.forceUpdate:
        final isForce = outcome == FakeUpdateOutcome.forceUpdate;
        final release = AppUpdateRelease(
          version: '0.2.0',
          buildNumber: 2,
          tag: 'v0.2.0',
          publishedAt: now,
          minSupportedVersion: isForce ? '0.2.0' : '0.1.0',
          releaseNotes: '## SubTrack v0.2.0\n\n- 三源自动更新演示版本',
          source: UpdateSource.cnb,
          arch: isMacOS ? 'arm64' : null,
          format: isMacOS ? 'dmg' : null,
          filename: isMacOS ? 'SubTrack-0.2.0-macos-arm64.dmg' : null,
          sizeBytes: isMacOS ? 32 * 1024 * 1024 : null,
          sha256: isMacOS
              ? 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
              : null,
          downloadUrls: isMacOS
              ? {
                  UpdateSource.cnb: Uri.parse(
                    'https://cnb.cool/a1meon/subtrack-releases/-/releases/download/v0.2.0/SubTrack-0.2.0-macos-arm64.dmg',
                  ),
                }
              : const {},
          testflightUrl: isMacOS
              ? null
              : Uri.parse('https://testflight.apple.com/join/SUBTRACK'),
        );
        final isDismissed =
            !force && !isForce && _dismissedVersion == release.version;
        _emit(
          AppUpdateState.available(
            release: release,
            currentVersion: currentVersion,
            checkedAt: now,
            isForceUpdate: isForce,
            isDismissed: isDismissed,
          ),
        );
        return AppUpdateAvailable(
          release: release,
          currentVersion: currentVersion,
          checkedAt: now,
          isForceUpdate: isForce,
          isDismissed: isDismissed,
        );

      case FakeUpdateOutcome.error:
        const msg = '所有更新源均不可用（演示错误态）';
        _emit(
          AppUpdateState.error(
            kind: AppUpdateErrorKind.allSourcesFailed,
            message: msg,
            lastCheckedAt: _state.lastCheckedAt,
          ),
        );
        return const AppUpdateCheckFailed(
          kind: AppUpdateErrorKind.allSourcesFailed,
          message: msg,
        );
    }
  }

  @override
  Future<RuleRefreshReport> checkRuleUpdates({bool force = false}) async =>
      const RuleRefreshReport(skippedReason: 'fake_data');

  @override
  Future<String?> downloadUpdate(AppUpdateRelease release) async {
    if (!isMacOS) {
      _emit(
        AppUpdateState.error(
          kind: AppUpdateErrorKind.unsupportedPlatform,
          message: '当前平台不支持应用内下载安装包',
          release: release,
        ),
      );
      return null;
    }
    _cancelled = false;
    final total = release.sizeBytes ?? 1024;
    for (final fraction in const [0.25, 0.5, 0.75, 1.0]) {
      if (_cancelled) {
        _emit(
          AppUpdateState.available(
            release: release,
            currentVersion: currentVersion,
            checkedAt: _clock.now().toUtc(),
            isForceUpdate: release.isForceUpdateFor(currentVersion),
          ),
        );
        return null;
      }
      _emit(
        AppUpdateState.downloading(
          release: release,
          source: release.source,
          receivedBytes: (total * fraction).round(),
          totalBytes: total,
          progress: fraction,
        ),
      );
      if (stepLatency > Duration.zero) {
        await Future<void>.delayed(stepLatency);
      }
    }
    final fakePath =
        '/tmp/subtrack-updates/${release.filename ?? 'SubTrack.dmg'}';
    _emit(AppUpdateState.verifying(release: release, filePath: fakePath));
    final sha =
        release.sha256 ??
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    _emit(
      AppUpdateState.readyToInstall(
        release: release,
        filePath: fakePath,
        sha256: sha,
      ),
    );
    return fakePath;
  }

  @override
  Future<void> cancelDownload() async {
    _cancelled = true;
  }

  @override
  Future<bool> openInstaller(String filePath) async {
    if (!isMacOS) return false;
    installerOpened = true;
    return true;
  }

  @override
  Future<void> quitForInstall() async {
    if (!isMacOS) return;
    quitRequested = true;
  }

  @override
  Future<bool> openExternalUpdatePage(Uri url) async {
    if (!UpdaterPlatform.isAllowlistedExternalUrl(url, isMacOS: isMacOS)) {
      return false;
    }
    lastOpenedExternalUrl = url;
    return true;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_stateController.close());
    unawaited(_dismissedController.close());
  }

  void _emit(AppUpdateState next) {
    _state = next;
    if (!_disposed && !_stateController.isClosed) {
      _stateController.add(next);
    }
  }
}
