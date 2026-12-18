import 'package:flutter/foundation.dart';

import '../../shared/semver.dart';

/// Priority-ordered release mirror sources (docs/architecture.md §11.2):
/// P1 CNB -> P2 Gitee -> P3 GitHub.
enum UpdateSource { cnb, gitee, github }

/// Machine-readable error category emitted by [MultiSourceUpdater].
enum AppUpdateErrorKind {
  network,
  verificationFailed,
  invalidManifest,
  allSourcesFailed,
  downloadFailed,
  hashMismatch,
  unsupportedPlatform,
  installFailed,
  unknown,
}

/// Verified release metadata parsed from a signed `latest.json` manifest
/// (`scripts/publish-release.sh`, docs/architecture.md §11.2).
@immutable
class AppUpdateRelease {
  AppUpdateRelease({
    required this.version,
    required this.buildNumber,
    required this.releaseNotes,
    required this.source,
    this.tag,
    this.publishedAt,
    this.minSupportedVersion,
    this.arch,
    this.format,
    this.filename,
    this.sizeBytes,
    this.sha256,
    Map<UpdateSource, Uri> downloadUrls = const {},
    this.testflightUrl,
    this.appStoreUrl,
  }) : downloadUrls = Map<UpdateSource, Uri>.unmodifiable(downloadUrls);

  /// Target semantic version (e.g. `1.2.0`).
  final String version;

  /// Target monotonically increasing build number.
  final int buildNumber;

  /// Release Git tag (e.g. `v1.2.0`), when present in `latest.json`.
  final String? tag;

  /// UTC publication timestamp of the manifest.
  final DateTime? publishedAt;

  /// Minimum supported app version. Current versions strictly below this value
  /// require a forced update.
  final String? minSupportedVersion;

  /// Markdown / plain-text release notes.
  final String releaseNotes;

  /// Mirror from which the verified `latest.json` was retrieved.
  final UpdateSource source;

  /// Target CPU architecture for desktop artifacts (e.g. `arm64`).
  final String? arch;

  /// Installer package format (e.g. `dmg`).
  final String? format;

  /// Sanitized artifact filename (e.g. `SubTrack-1.2.0-macos-arm64.dmg`).
  final String? filename;

  /// Declared installer byte length (`macos.size` / `sizeBytes`).
  final int? sizeBytes;

  /// Expected lowercase 64-character hex SHA-256 digest of the installer.
  final String? sha256;

  /// Verified HTTPS mirror download URLs ordered by [UpdateSource].
  final Map<UpdateSource, Uri> downloadUrls;

  /// iOS allowlisted TestFlight URL (`https://testflight.apple.com/...`).
  final Uri? testflightUrl;

  /// Optional iOS allowlisted App Store URL (`https://apps.apple.com/...`).
  final Uri? appStoreUrl;

  /// Preferred iOS external update URL (`testflightUrl` or `appStoreUrl`).
  Uri? get externalUpdateUrl => testflightUrl ?? appStoreUrl;

  /// Whether this release includes a verifiable desktop installer artifact.
  bool get hasDownloadableArtifact =>
      filename != null &&
      filename!.isNotEmpty &&
      sha256 != null &&
      sha256!.isNotEmpty &&
      downloadUrls.isNotEmpty;

  /// Returns `true` when [currentVersion] is strictly lower than
  /// [minSupportedVersion].
  bool isForceUpdateFor(String currentVersion) {
    final minRaw = minSupportedVersion;
    if (minRaw == null || minRaw.trim().isEmpty) return false;
    final current = SemVer.tryParse(currentVersion);
    final min = SemVer.tryParse(minRaw);
    if (current == null || min == null) return false;
    return current.compareTo(min) < 0;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppUpdateRelease &&
          version == other.version &&
          buildNumber == other.buildNumber &&
          tag == other.tag &&
          publishedAt == other.publishedAt &&
          minSupportedVersion == other.minSupportedVersion &&
          releaseNotes == other.releaseNotes &&
          source == other.source &&
          arch == other.arch &&
          format == other.format &&
          filename == other.filename &&
          sizeBytes == other.sizeBytes &&
          sha256 == other.sha256 &&
          mapEquals(downloadUrls, other.downloadUrls) &&
          testflightUrl == other.testflightUrl &&
          appStoreUrl == other.appStoreUrl;

  @override
  int get hashCode => Object.hash(
    version,
    buildNumber,
    tag,
    publishedAt,
    minSupportedVersion,
    releaseNotes,
    source,
    arch,
    format,
    filename,
    sizeBytes,
    sha256,
    Object.hashAll(
      downloadUrls.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    testflightUrl,
    appStoreUrl,
  );

  @override
  String toString() =>
      'AppUpdateRelease(version: $version+$buildNumber, source: ${source.name}, '
      'filename: $filename)';
}

/// Result returned by [MultiSourceUpdater.checkAppUpdate].
sealed class AppUpdateCheckResult {
  const AppUpdateCheckResult();
}

/// Current installation is already at or above the latest verified release.
final class AppUpdateUpToDate extends AppUpdateCheckResult {
  const AppUpdateUpToDate({
    required this.currentVersion,
    required this.source,
    required this.checkedAt,
  });

  final String currentVersion;
  final UpdateSource source;
  final DateTime checkedAt;
}

/// A verified newer release is available.
final class AppUpdateAvailable extends AppUpdateCheckResult {
  const AppUpdateAvailable({
    required this.release,
    required this.currentVersion,
    required this.checkedAt,
    this.isForceUpdate = false,
    this.isDismissed = false,
  });

  final AppUpdateRelease release;
  final String currentVersion;
  final DateTime checkedAt;
  final bool isForceUpdate;
  final bool isDismissed;
}

/// Update check was skipped (e.g. within 24h throttle, missing public key, or
/// fake-data mode).
final class AppUpdateSkipped extends AppUpdateCheckResult {
  const AppUpdateSkipped({required this.reason});

  final String reason;
}

/// Update check failed across all configured mirrors or failed verification.
final class AppUpdateCheckFailed extends AppUpdateCheckResult {
  const AppUpdateCheckFailed({required this.kind, required this.message});

  final AppUpdateErrorKind kind;

  /// Redacted, user/log-safe diagnostic summary.
  final String message;
}
