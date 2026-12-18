import 'package:freezed_annotation/freezed_annotation.dart';

import 'app_update_models.dart';

part 'app_update_state.freezed.dart';

/// Lifecycle state of the multi-source app updater (docs/architecture.md §11.2, §13.2).
@freezed
sealed class AppUpdateState with _$AppUpdateState {
  const AppUpdateState._();

  /// No update check has completed in this session yet (or reset to idle).
  const factory AppUpdateState.idle({DateTime? lastCheckedAt}) = AppUpdateIdle;

  /// Actively querying CNB -> Gitee -> GitHub for a signed `latest.json`.
  const factory AppUpdateState.checking({DateTime? lastCheckedAt}) =
      AppUpdateChecking;

  /// Current app version is already at or above the latest signed release.
  const factory AppUpdateState.upToDate({
    required String currentVersion,
    required UpdateSource source,
    required DateTime checkedAt,
  }) = AppUpdateStateUpToDate;

  /// A verified newer release is available to download (macOS) or open (iOS).
  const factory AppUpdateState.available({
    required AppUpdateRelease release,
    required String currentVersion,
    required DateTime checkedAt,
    @Default(false) bool isForceUpdate,
    @Default(false) bool isDismissed,
  }) = AppUpdateStateAvailable;

  /// Streaming the desktop installer package from [source].
  const factory AppUpdateState.downloading({
    required AppUpdateRelease release,
    required UpdateSource source,
    required int receivedBytes,
    int? totalBytes,
    double? progress,
  }) = AppUpdateDownloading;

  /// Verifying the downloaded installer's SHA-256 digest before enabling install.
  const factory AppUpdateState.verifying({
    required AppUpdateRelease release,
    required String filePath,
  }) = AppUpdateVerifying;

  /// Installer passed SHA-256 verification and is ready to mount/open.
  const factory AppUpdateState.readyToInstall({
    required AppUpdateRelease release,
    required String filePath,
    required String sha256,
  }) = AppUpdateReadyToInstall;

  /// Last check, download, verification, or install attempt failed.
  const factory AppUpdateState.error({
    required AppUpdateErrorKind kind,
    required String message,
    DateTime? lastCheckedAt,
    AppUpdateRelease? release,
  }) = AppUpdateError;

  /// Timestamp of the most recent completed check, if known.
  DateTime? get lastCheckedAt => switch (this) {
    AppUpdateIdle(:final lastCheckedAt) => lastCheckedAt,
    AppUpdateChecking(:final lastCheckedAt) => lastCheckedAt,
    AppUpdateStateUpToDate(:final checkedAt) => checkedAt,
    AppUpdateStateAvailable(:final checkedAt) => checkedAt,
    AppUpdateDownloading() => null,
    AppUpdateVerifying() => null,
    AppUpdateReadyToInstall() => null,
    AppUpdateError(:final lastCheckedAt) => lastCheckedAt,
  };

  /// Associated release metadata, when present in this state.
  AppUpdateRelease? get release => switch (this) {
    AppUpdateStateAvailable(:final release) => release,
    AppUpdateDownloading(:final release) => release,
    AppUpdateVerifying(:final release) => release,
    AppUpdateReadyToInstall(:final release) => release,
    AppUpdateError(:final release) => release,
    AppUpdateIdle() || AppUpdateChecking() || AppUpdateStateUpToDate() => null,
  };
}
