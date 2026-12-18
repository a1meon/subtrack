import 'dart:convert';

import 'package:updater_platform/updater_platform.dart';

import '../../reader/rule_verifier.dart';
import '../../shared/semver.dart';
import '../../shared/sha256.dart';
import '../repositories/app_update_models.dart';
import 'multi_source_release_client.dart';
import 'safe_http_downloader.dart';
import 'updater_platform_bridge.dart';

/// Machine-readable reason why `latest.json` verification or parsing failed.
enum ManifestParseErrorKind { signatureInvalid, malformedManifest }

/// Result of verifying and parsing a signed `latest.json` manifest.
class ManifestParseResult {
  const ManifestParseResult.ok(this.release)
    : errorKind = null,
      errorDetail = null;

  const ManifestParseResult.failed(this.errorKind, this.errorDetail)
    : release = null;

  final AppUpdateRelease? release;
  final ManifestParseErrorKind? errorKind;
  final String? errorDetail;

  bool get isValid => release != null;
}

/// Verifies top-level Ed25519 signature (RFC 8032 via [RuleVerifier]) and
/// parses `latest.json` emitted by `scripts/publish-release.sh`
/// (docs/architecture.md §11.2).
class AppUpdateManifestParser {
  AppUpdateManifestParser({
    required this.verifier,
    this.urlSecurityPolicy = UriSecurityPolicy.strict,
  });

  final RuleVerifier verifier;
  final UriSecurityPolicy urlSecurityPolicy;

  /// Verifies [rawJson] with Ed25519 and parses platform-specific fields for
  /// [targetPlatform].
  ManifestParseResult verifyAndParse(
    String rawJson, {
    required UpdateSource source,
    required UpdaterTargetPlatform targetPlatform,
  }) {
    final verification = verifier.verifyJsonString(
      rawJson,
      label: 'latest.json(${source.name})',
    );
    if (!verification.isValid) {
      return ManifestParseResult.failed(
        ManifestParseErrorKind.signatureInvalid,
        verification.detail ?? 'Ed25519 signature verification failed',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on Object {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Manifest is not valid JSON',
      );
    }
    if (decoded is! Map<String, Object?>) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Manifest root must be a JSON object',
      );
    }

    final schema = decoded['schema'];
    if (schema is! int || schema != 1) {
      return ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Unsupported latest.json schema: $schema',
      );
    }

    final topVersion = _optionalString(decoded['version']);
    final topBuild = _optionalPositiveInt(decoded['buildNumber']);
    final tag = _optionalString(decoded['tag']);
    if (tag != null && !MultiSourceReleaseClient.isSafePathSegment(tag)) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Manifest tag contains unsafe characters',
      );
    }

    final publishedAtRaw = _optionalString(decoded['publishedAt']);
    final publishedAt = publishedAtRaw != null
        ? DateTime.tryParse(publishedAtRaw)?.toUtc()
        : null;
    final topMinSupported = _optionalString(decoded['minSupportedVersion']);
    final topNotes = _optionalString(decoded['releaseNotes']) ?? '';

    final mirrorsRaw = decoded['mirrors'];
    final mirrorTemplates = _parseMirrorTemplates(mirrorsRaw);

    if (targetPlatform == UpdaterTargetPlatform.iOS) {
      return _parseIos(
        decoded: decoded,
        source: source,
        topVersion: topVersion,
        topBuild: topBuild,
        tag: tag,
        publishedAt: publishedAt,
        topMinSupported: topMinSupported,
        topNotes: topNotes,
      );
    }

    return _parseMacOs(
      decoded: decoded,
      source: source,
      topVersion: topVersion,
      topBuild: topBuild,
      tag: tag,
      publishedAt: publishedAt,
      topMinSupported: topMinSupported,
      topNotes: topNotes,
      mirrorTemplates: mirrorTemplates,
    );
  }

  ManifestParseResult _parseMacOs({
    required Map<String, Object?> decoded,
    required UpdateSource source,
    required String? topVersion,
    required int? topBuild,
    required String? tag,
    required DateTime? publishedAt,
    required String? topMinSupported,
    required String topNotes,
    required Map<UpdateSource, String> mirrorTemplates,
  }) {
    final macRaw = decoded['macos'];
    if (macRaw is! Map<String, Object?>) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Manifest missing macos section',
      );
    }

    final versionRaw = _optionalString(macRaw['latestVersion']) ?? topVersion;
    if (versionRaw == null || SemVer.tryParse(versionRaw) == null) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Invalid macos.latestVersion',
      );
    }

    final buildNumber =
        _optionalPositiveInt(macRaw['latestBuild']) ?? topBuild ?? 1;

    final minSupported =
        _optionalString(macRaw['minSupportedVersion']) ?? topMinSupported;
    if (minSupported != null && SemVer.tryParse(minSupported) == null) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Invalid minSupportedVersion',
      );
    }

    final releaseNotes = _optionalString(macRaw['releaseNotes']) ?? topNotes;
    final arch = _optionalString(macRaw['arch']);
    final format = _optionalString(macRaw['format']);
    final filename = _optionalString(macRaw['filename']);
    if (filename == null ||
        !MultiSourceReleaseClient.isSafePathSegment(filename) ||
        !filename.toLowerCase().endsWith('.dmg')) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Invalid or unsupported macos.filename (must be a safe .dmg filename)',
      );
    }

    final sizeBytes =
        _optionalNonNegativeInt(macRaw['size']) ??
        _optionalNonNegativeInt(macRaw['sizeBytes']);

    final sha256 = normalizeSha256Hex(_optionalString(macRaw['sha256']));
    if (sha256 == null) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Invalid or missing macos.sha256',
      );
    }

    final urlsRaw = macRaw['urls'] ?? macRaw['artifacts'];
    final downloadUrls = _parseDownloadUrls(
      urlsRaw: urlsRaw,
      mirrorTemplates: mirrorTemplates,
      filename: filename,
    );
    if (downloadUrls.isEmpty) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'No valid HTTPS download URLs in macos section',
      );
    }

    return ManifestParseResult.ok(
      AppUpdateRelease(
        version: SemVer.parse(versionRaw).canonical,
        buildNumber: buildNumber,
        tag: tag,
        publishedAt: publishedAt,
        minSupportedVersion: minSupported != null
            ? SemVer.parse(minSupported).canonical
            : null,
        releaseNotes: releaseNotes,
        source: source,
        arch: arch,
        format: format,
        filename: filename,
        sizeBytes: sizeBytes,
        sha256: sha256,
        downloadUrls: downloadUrls,
      ),
    );
  }

  ManifestParseResult _parseIos({
    required Map<String, Object?> decoded,
    required UpdateSource source,
    required String? topVersion,
    required int? topBuild,
    required String? tag,
    required DateTime? publishedAt,
    required String? topMinSupported,
    required String topNotes,
  }) {
    final iosRaw = decoded['ios'];
    if (iosRaw is! Map<String, Object?>) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Manifest missing ios section',
      );
    }

    final versionRaw = _optionalString(iosRaw['latestVersion']) ?? topVersion;
    if (versionRaw == null || SemVer.tryParse(versionRaw) == null) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Invalid ios.latestVersion',
      );
    }

    final buildNumber =
        _optionalPositiveInt(iosRaw['latestBuild']) ?? topBuild ?? 1;

    final minSupported =
        _optionalString(iosRaw['minSupportedVersion']) ?? topMinSupported;
    if (minSupported != null && SemVer.tryParse(minSupported) == null) {
      return const ManifestParseResult.failed(
        ManifestParseErrorKind.malformedManifest,
        'Invalid minSupportedVersion',
      );
    }

    final releaseNotes = _optionalString(iosRaw['releaseNotes']) ?? topNotes;

    final rawTestflight = _optionalString(iosRaw['testflightUrl']);
    Uri? testflightUrl;
    if (rawTestflight != null) {
      final parsed = Uri.tryParse(rawTestflight);
      if (parsed == null ||
          !UpdaterPlatform.isAllowlistedExternalUrl(parsed, isMacOS: false)) {
        return const ManifestParseResult.failed(
          ManifestParseErrorKind.malformedManifest,
          'ios.testflightUrl is not an allowlisted Apple HTTPS host',
        );
      }
      testflightUrl = parsed;
    }

    final rawAppStore = _optionalString(iosRaw['appStoreUrl']);
    Uri? appStoreUrl;
    if (rawAppStore != null) {
      final parsed = Uri.tryParse(rawAppStore);
      if (parsed == null ||
          !UpdaterPlatform.isAllowlistedExternalUrl(parsed, isMacOS: false)) {
        return const ManifestParseResult.failed(
          ManifestParseErrorKind.malformedManifest,
          'ios.appStoreUrl is not an allowlisted Apple HTTPS host',
        );
      }
      appStoreUrl = parsed;
    }

    return ManifestParseResult.ok(
      AppUpdateRelease(
        version: SemVer.parse(versionRaw).canonical,
        buildNumber: buildNumber,
        tag: tag,
        publishedAt: publishedAt,
        minSupportedVersion: minSupported != null
            ? SemVer.parse(minSupported).canonical
            : null,
        releaseNotes: releaseNotes,
        source: source,
        testflightUrl: testflightUrl,
        appStoreUrl: appStoreUrl,
      ),
    );
  }

  Map<UpdateSource, String> _parseMirrorTemplates(Object? raw) {
    if (raw is! Map<String, Object?>) return const {};
    final out = <UpdateSource, String>{};
    for (final source in UpdateSource.values) {
      final value = _optionalString(raw[source.name]);
      if (value != null) {
        out[source] = value;
      }
    }
    return out;
  }

  Map<UpdateSource, Uri> _parseDownloadUrls({
    required Object? urlsRaw,
    required Map<UpdateSource, String> mirrorTemplates,
    required String filename,
  }) {
    final result = <UpdateSource, Uri>{};

    if (urlsRaw is Map<String, Object?>) {
      for (final source in UpdateSource.values) {
        final raw = _optionalString(urlsRaw[source.name]);
        if (raw == null) continue;
        final uri = _validateDownloadUri(raw);
        if (uri != null) {
          result[source] = uri;
        }
      }
    }

    if (result.isEmpty && mirrorTemplates.isNotEmpty) {
      for (final source in UpdateSource.values) {
        final template = mirrorTemplates[source];
        if (template == null) continue;
        final expanded = template.replaceAll('{filename}', filename);
        final uri = _validateDownloadUri(expanded);
        if (uri != null) {
          result[source] = uri;
        }
      }
    }

    return result;
  }

  Uri? _validateDownloadUri(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri == null) return null;
    try {
      urlSecurityPolicy.validateSynchronously(uri);
      return uri;
    } on SafeHttpException {
      return null;
    }
  }

  static String? _optionalString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static int? _optionalPositiveInt(Object? value) {
    if (value is int && value > 0) return value;
    return null;
  }

  static int? _optionalNonNegativeInt(Object? value) {
    if (value is int && value >= 0) return value;
    return null;
  }
}
