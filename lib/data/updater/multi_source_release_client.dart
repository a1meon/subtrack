import 'dart:convert';
import 'dart:io' show HttpStatus;

import '../../app/env.dart';
import '../../shared/app_logger.dart';
import '../../shared/log_redactor.dart';
import '../repositories/app_update_models.dart';
import 'safe_http_downloader.dart';

/// Configuration for the three public release mirrors (`a1meon/subtrack-releases`,
/// `a1meon_admin/subtrack-releases` on Gitee; docs/architecture.md §11.2).
/// Empty URLs disable that mirror.
class MultiSourceEndpoints {
  const MultiSourceEndpoints({
    this.cnbBaseUrl = AppEnv.updateSourceCnb,
    this.giteeDownloadBaseUrl = AppEnv.updateSourceGitee,
    this.giteeApiLatestUrl = AppEnv.updateSourceGiteeApiLatest,
    this.githubBaseUrl = AppEnv.updateSourceGithub,
  });

  final String cnbBaseUrl;
  final String giteeDownloadBaseUrl;
  final String giteeApiLatestUrl;
  final String githubBaseUrl;

  bool get hasAnySource =>
      cnbBaseUrl.trim().isNotEmpty ||
      (giteeDownloadBaseUrl.trim().isNotEmpty &&
          giteeApiLatestUrl.trim().isNotEmpty) ||
      githubBaseUrl.trim().isNotEmpty;
}

/// Caller validation result for a downloaded text payload from one mirror.
sealed class SourcePayloadValidation<T> {
  const SourcePayloadValidation();
}

/// Payload passed signature, schema, and anti-rollback validation.
final class SourcePayloadAccepted<T> extends SourcePayloadValidation<T> {
  const SourcePayloadAccepted(this.value);

  final T value;
}

/// Payload failed validation; the client should log and try the next mirror.
final class SourcePayloadRejected<T> extends SourcePayloadValidation<T> {
  const SourcePayloadRejected(
    this.reason, {
    this.isVerificationFailure = false,
  });

  final String reason;
  final bool isVerificationFailure;
}

/// Outcome of attempting to fetch and validate an asset across CNB -> Gitee ->
/// GitHub.
sealed class MultiSourceFetchResult<T> {
  const MultiSourceFetchResult();
}

/// A mirror returned a valid payload accepted by the caller validator.
final class MultiSourceFetchSuccess<T> extends MultiSourceFetchResult<T> {
  const MultiSourceFetchSuccess({
    required this.source,
    required this.value,
    required this.rawBody,
    this.etag,
  });

  final UpdateSource source;
  final T value;
  final String rawBody;
  final String? etag;
}

/// A mirror returned HTTP 304 Not Modified for the cached ETag.
final class MultiSourceFetchNotModified<T> extends MultiSourceFetchResult<T> {
  const MultiSourceFetchNotModified({required this.source, this.etag});

  final UpdateSource source;
  final String? etag;
}

/// All configured mirrors failed or had their payloads rejected.
final class MultiSourceFetchFailure<T> extends MultiSourceFetchResult<T> {
  const MultiSourceFetchFailure({
    required this.hadVerificationFailure,
    required this.hadNetworkOrHttpFailure,
    required this.attemptedSources,
    required this.summary,
    this.allSourcesNotFound = false,
  });

  final bool hadVerificationFailure;
  final bool hadNetworkOrHttpFailure;
  final List<UpdateSource> attemptedSources;
  final String summary;

  /// True when every attempted mirror returned HTTP 404 (or an empty release
  /// list), indicating no release has been published yet rather than an outage.
  final bool allSourcesNotFound;
}

/// Resolves and downloads release assets across P1 CNB -> P2 Gitee (two-step
/// OpenAPI v5 `tag_name` resolution + release attachment) -> P3 GitHub
/// (docs/architecture.md §11.2).
class MultiSourceReleaseClient {
  MultiSourceReleaseClient({
    SafeHttpDownloader? downloader,
    this.endpoints = const MultiSourceEndpoints(),
  }) : _downloader = downloader ?? SafeHttpDownloader();

  final SafeHttpDownloader _downloader;
  final MultiSourceEndpoints endpoints;

  static final RegExp _safeSegmentPattern = RegExp(r'^[A-Za-z0-9._-]+$');

  /// Validates a release tag name or asset filename segment against path
  /// traversal and URL injection (`^[A-Za-z0-9._-]+$`, no `..`, not `.`).
  static bool isSafePathSegment(String? value) {
    if (value == null) return false;
    if (value.isEmpty || value.length > 128) return false;
    if (value == '.' || value == '..' || value.contains('..')) return false;
    return _safeSegmentPattern.hasMatch(value);
  }

  /// Fetches [assetName] (e.g. `latest.json` or `rules-latest.json`) trying
  /// P1 CNB -> P2 Gitee -> P3 GitHub in priority order.
  ///
  /// Any source that is unconfigured is skipped. Any source that fails network,
  /// redirect/SSRF, HTTP status, Gitee `tag_name` validation, or [validate]
  /// triggers a redacted warning and smooth fallback to the next mirror.
  Future<MultiSourceFetchResult<T>> fetchAssetWithFallback<T>({
    required String assetName,
    required SourcePayloadValidation<T> Function(
      UpdateSource source,
      String body,
      String? etag,
    )
    validate,
    Map<UpdateSource, String?> etags = const {},
    int maxBytes = 5 * 1024 * 1024,
  }) async {
    if (!isSafePathSegment(assetName)) {
      return MultiSourceFetchFailure<T>(
        hadVerificationFailure: false,
        hadNetworkOrHttpFailure: false,
        attemptedSources: const [],
        summary: 'Invalid release asset name',
      );
    }

    final attempted = <UpdateSource>[];
    final errors = <String>[];
    var hadVerificationFailure = false;
    var hadNetworkOrHttpFailure = false;
    var notFoundCount = 0;

    for (final source in UpdateSource.values) {
      if (!_isSourceConfigured(source)) continue;
      attempted.add(source);

      final Uri assetUri;
      try {
        final resolved = await _resolveAssetUri(source, assetName);
        if (resolved == null) {
          hadNetworkOrHttpFailure = true;
          errors.add('${source.name}: unconfigured');
          continue;
        }
        assetUri = resolved;
      } on SafeHttpException catch (e) {
        hadNetworkOrHttpFailure = true;
        if (e.statusCode == HttpStatus.notFound) {
          notFoundCount++;
        }
        final safeMsg = LogRedactor.redact(e.message);
        appLogger.w(
          'Updater source [${source.name}] failed resolving $assetName: $safeMsg',
        );
        errors.add('${source.name}: $safeMsg');
        continue;
      } on FormatException catch (e) {
        hadNetworkOrHttpFailure = true;
        final safeMsg = LogRedactor.redact(e.message);
        appLogger.w(
          'Updater source [${source.name}] invalid response for $assetName: $safeMsg',
        );
        errors.add('${source.name}: $safeMsg');
        continue;
      }

      final SafeTextResponse response;
      try {
        response = await _downloader.fetchText(
          assetUri,
          etag: etags[source],
          maxBytes: maxBytes,
        );
      } on SafeHttpException catch (e) {
        hadNetworkOrHttpFailure = true;
        if (e.statusCode == HttpStatus.notFound) {
          notFoundCount++;
        }
        final safeMsg = LogRedactor.redact(e.message);
        appLogger.w(
          'Updater source [${source.name}] fetch failed for $assetName: $safeMsg',
        );
        errors.add('${source.name}: $safeMsg');
        continue;
      }

      if (response.statusCode == HttpStatus.notModified) {
        return MultiSourceFetchNotModified<T>(
          source: source,
          etag: response.etag ?? etags[source],
        );
      }

      if (response.statusCode != HttpStatus.ok || response.body == null) {
        hadNetworkOrHttpFailure = true;
        if (response.statusCode == HttpStatus.notFound) {
          notFoundCount++;
        }
        appLogger.w(
          'Updater source [${source.name}] returned HTTP ${response.statusCode} '
          'for $assetName',
        );
        errors.add('${source.name}: HTTP ${response.statusCode}');
        continue;
      }

      final validation = validate(source, response.body!, response.etag);
      switch (validation) {
        case SourcePayloadAccepted<T>(:final value):
          return MultiSourceFetchSuccess<T>(
            source: source,
            value: value,
            rawBody: response.body!,
            etag: response.etag,
          );
        case SourcePayloadRejected<T>(
          :final reason,
          :final isVerificationFailure,
        ):
          if (isVerificationFailure) {
            hadVerificationFailure = true;
          } else {
            hadNetworkOrHttpFailure = true;
          }
          final safeReason = LogRedactor.redact(reason);
          appLogger.w(
            'Updater source [${source.name}] payload rejected for $assetName: '
            '$safeReason',
          );
          errors.add('${source.name}: $safeReason');
      }
    }

    return MultiSourceFetchFailure<T>(
      hadVerificationFailure: hadVerificationFailure,
      hadNetworkOrHttpFailure: hadNetworkOrHttpFailure,
      attemptedSources: List.unmodifiable(attempted),
      allSourcesNotFound:
          attempted.isNotEmpty &&
          notFoundCount == attempted.length &&
          !hadVerificationFailure,
      summary: errors.isEmpty
          ? 'No update sources configured'
          : errors.join('; '),
    );
  }

  /// Exposes the underlying [SafeHttpDownloader] for streaming installer files.
  SafeHttpDownloader get downloader => _downloader;

  bool _isSourceConfigured(UpdateSource source) => switch (source) {
    UpdateSource.cnb => endpoints.cnbBaseUrl.trim().isNotEmpty,
    UpdateSource.gitee =>
      endpoints.giteeDownloadBaseUrl.trim().isNotEmpty &&
          endpoints.giteeApiLatestUrl.trim().isNotEmpty,
    UpdateSource.github => endpoints.githubBaseUrl.trim().isNotEmpty,
  };

  Future<Uri?> _resolveAssetUri(UpdateSource source, String assetName) async {
    switch (source) {
      case UpdateSource.cnb:
        return _joinBase(endpoints.cnbBaseUrl, assetName);
      case UpdateSource.github:
        return _joinBase(endpoints.githubBaseUrl, assetName);
      case UpdateSource.gitee:
        final apiUri = Uri.tryParse(endpoints.giteeApiLatestUrl.trim());
        if (apiUri == null) {
          throw const FormatException('Invalid Gitee API latest URL');
        }
        final apiResp = await _downloader.fetchText(
          apiUri,
          maxBytes: 1024 * 1024,
          headers: const {'Accept': 'application/json'},
        );
        if (apiResp.statusCode != HttpStatus.ok || apiResp.body == null) {
          throw SafeHttpException(
            SafeHttpErrorKind.httpStatus,
            'Gitee releases/latest returned HTTP ${apiResp.statusCode}',
            statusCode: apiResp.statusCode,
          );
        }
        final Object? decoded;
        try {
          decoded = jsonDecode(apiResp.body!);
        } on Object {
          throw const FormatException(
            'Gitee releases/latest is not valid JSON',
          );
        }
        if (decoded is List && decoded.isEmpty) {
          throw SafeHttpException(
            SafeHttpErrorKind.httpStatus,
            'Gitee releases/latest returned an empty release list',
            statusCode: HttpStatus.notFound,
          );
        }
        if (decoded is! Map<String, Object?>) {
          throw const FormatException(
            'Gitee releases/latest response must be a JSON object',
          );
        }
        if (decoded.isEmpty) {
          throw SafeHttpException(
            SafeHttpErrorKind.httpStatus,
            'Gitee releases/latest returned an empty object',
            statusCode: HttpStatus.notFound,
          );
        }
        final tagName = decoded['tag_name'];
        if (tagName is! String || !isSafePathSegment(tagName)) {
          throw const FormatException(
            'Gitee releases/latest returned unsafe or missing tag_name',
          );
        }
        final base = _normalizeTrailingSlash(endpoints.giteeDownloadBaseUrl);
        return Uri.parse('$base$tagName/$assetName');
    }
  }

  static Uri _joinBase(String rawBase, String assetName) {
    final base = _normalizeTrailingSlash(rawBase);
    return Uri.parse('$base$assetName');
  }

  static String _normalizeTrailingSlash(String raw) {
    final trimmed = raw.trim();
    return trimmed.endsWith('/') ? trimmed : '$trimmed/';
  }
}
