import 'dart:async';
import 'dart:convert';
import 'dart:io'
    show
        File,
        HttpClient,
        HttpClientResponse,
        HttpHeaders,
        HttpStatus,
        IOSink,
        InternetAddress,
        InternetAddressType;

import '../../app/system_proxy_http_overrides.dart';
import '../../shared/app_logger.dart';
import '../../shared/log_redactor.dart';
import '../../shared/sha256.dart';

/// Machine-readable reason a [SafeHttpDownloader] request failed.
enum SafeHttpErrorKind {
  insecureScheme,
  ssrfBlocked,
  tooManyRedirects,
  invalidRedirect,
  timeout,
  cancelled,
  responseTooLarge,
  httpStatus,
  network,
}

/// Exception thrown by [SafeHttpDownloader] with a redacted diagnostic message.
class SafeHttpException implements Exception {
  SafeHttpException(this.kind, String message, {this.statusCode})
    : message = LogRedactor.redact(message);

  final SafeHttpErrorKind kind;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'SafeHttpException(${kind.name}): $message';
}

/// Cooperative cancellation token for streaming installer downloads.
class DownloadCancellationToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
  }
}

/// Result of a text/JSON GET through [SafeHttpDownloader].
class SafeTextResponse {
  const SafeTextResponse({
    required this.statusCode,
    required this.finalUri,
    this.body,
    this.etag,
  });

  final int statusCode;
  final Uri finalUri;
  final String? body;
  final String? etag;
}

/// Result of a streaming file download through [SafeHttpDownloader].
class SafeFileDownloadResult {
  const SafeFileDownloadResult({
    required this.finalUri,
    required this.bytesWritten,
    required this.sha256Hex,
  });

  final Uri finalUri;
  final int bytesWritten;
  final String sha256Hex;
}

/// Signature for DNS resolution used in SSRF defense.
typedef DnsLookup = Future<List<InternetAddress>> Function(String host);

/// Validates request and redirect target URIs against protocol downgrade and
/// SSRF (loopback / RFC 1918 / link-local / metadata / private IPv6) attacks.
class UriSecurityPolicy {
  const UriSecurityPolicy({
    this.requireHttps = true,
    this.blockPrivateAddresses = true,
    this.resolveDns = true,
    this.dnsLookup,
    this.shouldSkipDnsForUri,
  });

  /// Strict production policy: HTTPS-only + private/loopback IP + DNS SSRF
  /// blocking on every hop.
  static const UriSecurityPolicy strict = UriSecurityPolicy();

  final bool requireHttps;
  final bool blockPrivateAddresses;
  final bool resolveDns;
  final DnsLookup? dnsLookup;

  /// Optional predicate returning `true` when DNS lookup should be skipped for
  /// a URI (for example, when routed through a system HTTP proxy).
  final bool Function(Uri uri)? shouldSkipDnsForUri;

  /// Synchronously validates scheme, userInfo, host syntax, and IP literals.
  /// Throws [SafeHttpException] on violation.
  void validateSynchronously(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (requireHttps) {
      if (scheme != 'https') {
        throw SafeHttpException(
          SafeHttpErrorKind.insecureScheme,
          'Rejected non-HTTPS URL scheme: $scheme',
        );
      }
    } else if (scheme != 'https' && scheme != 'http') {
      throw SafeHttpException(
        SafeHttpErrorKind.insecureScheme,
        'Rejected unsupported URL scheme: $scheme',
      );
    }

    if (uri.userInfo.isNotEmpty) {
      throw SafeHttpException(
        SafeHttpErrorKind.ssrfBlocked,
        'Rejected URL containing embedded userInfo',
      );
    }

    final host = _normalizeHost(uri.host);
    if (host.isEmpty) {
      throw SafeHttpException(
        SafeHttpErrorKind.ssrfBlocked,
        'Rejected URL with empty host',
      );
    }

    if (!blockPrivateAddresses) return;

    if (isForbiddenHostname(host)) {
      throw SafeHttpException(
        SafeHttpErrorKind.ssrfBlocked,
        'Blocked private/local hostname: $host',
      );
    }

    final ip = InternetAddress.tryParse(host);
    if (ip != null && isPrivateOrReservedAddress(ip)) {
      throw SafeHttpException(
        SafeHttpErrorKind.ssrfBlocked,
        'Blocked private/reserved IP target: $host',
      );
    }
  }

  /// Validates [uri] synchronously and (when enabled and not proxied) verifies
  /// resolved DNS records do not point to private/loopback/metadata IPs.
  Future<void> validate(Uri uri) async {
    validateSynchronously(uri);
    if (!blockPrivateAddresses || !resolveDns) return;

    final host = _normalizeHost(uri.host);
    if (InternetAddress.tryParse(host) != null) return;

    final skipDns = shouldSkipDnsForUri?.call(uri) ?? _isProxiedBySystem(uri);
    if (skipDns) return;

    final lookup = dnsLookup ?? InternetAddress.lookup;
    final List<InternetAddress> addresses;
    try {
      addresses = await lookup(host);
    } on Object {
      // Let the actual HttpClient connection report network/DNS failure.
      return;
    }

    for (final addr in addresses) {
      if (isPrivateOrReservedAddress(addr)) {
        throw SafeHttpException(
          SafeHttpErrorKind.ssrfBlocked,
          'Blocked DNS resolution to private/reserved address for $host',
        );
      }
    }
  }

  static bool _isProxiedBySystem(Uri uri) {
    final installed = SystemProxyHttpOverrides.installed;
    if (installed == null) return false;
    final directive = installed.findProxy(uri);
    return directive.toUpperCase().contains('PROXY ');
  }

  static String _normalizeHost(String raw) {
    var host = raw.trim().toLowerCase();
    if (host.startsWith('[') && host.endsWith(']') && host.length > 2) {
      host = host.substring(1, host.length - 1);
    }
    if (host.endsWith('.') && host.length > 1) {
      host = host.substring(0, host.length - 1);
    }
    return host;
  }

  /// Returns `true` for loopback or mDNS/internal-only hostnames.
  static bool isForbiddenHostname(String normalizedHost) {
    return normalizedHost == 'localhost' ||
        normalizedHost.endsWith('.localhost') ||
        normalizedHost == 'localhost.localdomain' ||
        normalizedHost.endsWith('.local') ||
        normalizedHost.endsWith('.internal') ||
        normalizedHost == 'ip6-localhost' ||
        normalizedHost == 'ip6-loopback';
  }

  /// Returns `true` if [address] is loopback, RFC 1918 private, link-local /
  /// cloud metadata, CGNAT, unspecified, multicast, IPv6 ULA, or an IPv4-mapped
  /// IPv6 address wrapping any of the above.
  static bool isPrivateOrReservedAddress(InternetAddress address) {
    if (address.type == InternetAddressType.IPv4) {
      return _isPrivateIpv4(address.rawAddress);
    }
    if (address.type == InternetAddressType.IPv6) {
      final bytes = address.rawAddress;
      if (bytes.length != 16) return true;

      // :: (unspecified) and ::1 (loopback)
      var allZeroPrefix = true;
      for (var i = 0; i < 15; i++) {
        if (bytes[i] != 0) {
          allZeroPrefix = false;
          break;
        }
      }
      if (allZeroPrefix && (bytes[15] == 0 || bytes[15] == 1)) return true;

      // IPv4-mapped IPv6 ::ffff:0:0/96
      var isIpv4Mapped = true;
      for (var i = 0; i < 10; i++) {
        if (bytes[i] != 0) {
          isIpv4Mapped = false;
          break;
        }
      }
      if (isIpv4Mapped && bytes[10] == 0xff && bytes[11] == 0xff) {
        return _isPrivateIpv4(bytes.sublist(12, 16));
      }

      // fc00::/7 (Unique Local Addresses)
      if ((bytes[0] & 0xfe) == 0xfc) return true;

      // fe80::/10 (Link-local) and fec0::/10 (Site-local deprecated)
      if (bytes[0] == 0xfe && (bytes[1] & 0xc0) == 0x80) return true;
      if (bytes[0] == 0xfe && (bytes[1] & 0xc0) == 0xc0) return true;

      // ff00::/8 (Multicast)
      if (bytes[0] == 0xff) return true;

      return false;
    }
    return true;
  }

  static bool _isPrivateIpv4(List<int> b) {
    if (b.length != 4) return true;
    final b0 = b[0];
    final b1 = b[1];
    // 0.0.0.0/8 (unspecified)
    if (b0 == 0) return true;
    // 10.0.0.0/8 (RFC 1918)
    if (b0 == 10) return true;
    // 100.64.0.0/10 (CGNAT / Shared Address Space)
    if (b0 == 100 && (b1 & 0xc0) == 64) return true;
    // 127.0.0.0/8 (Loopback)
    if (b0 == 127) return true;
    // 169.254.0.0/16 (Link-local / Cloud metadata 169.254.169.254)
    if (b0 == 169 && b1 == 254) return true;
    // 172.16.0.0/12 (RFC 1918)
    if (b0 == 172 && b1 >= 16 && b1 <= 31) return true;
    // 192.168.0.0/16 (RFC 1918)
    if (b0 == 192 && b1 == 168) return true;
    // 224.0.0.0/4 (Multicast) and 240.0.0.0/4 (Reserved / Broadcast)
    if (b0 >= 224) return true;
    return false;
  }
}

/// Hardened HTTP client wrapper for release metadata and binary installers.
///
/// - Uses standard `dart:io` [HttpClient], automatically inheriting the global
///   [SystemProxyHttpOverrides].
/// - Manually follows HTTPS `301`/`302`/`303`/`307`/`308` redirects up to
///   [maxRedirects] hops, validating EVERY hop against [securityPolicy].
class SafeHttpDownloader {
  SafeHttpDownloader({
    this.securityPolicy = UriSecurityPolicy.strict,
    this.maxRedirects = 5,
    this.requestTimeout = const Duration(seconds: 12),
    this.downloadIdleTimeout = const Duration(seconds: 30),
    this.userAgent = 'SubTrack-Updater',
    HttpClient Function()? clientFactory,
  }) : _clientFactory = clientFactory ?? HttpClient.new;

  static const Set<int> _redirectStatuses = <int>{
    HttpStatus.movedPermanently, // 301
    HttpStatus.found, // 302
    HttpStatus.seeOther, // 303
    HttpStatus.temporaryRedirect, // 307
    HttpStatus.permanentRedirect, // 308
  };

  final UriSecurityPolicy securityPolicy;
  final int maxRedirects;
  final Duration requestTimeout;
  final Duration downloadIdleTimeout;
  final String userAgent;
  final HttpClient Function() _clientFactory;

  /// Fetches UTF-8 text (e.g. `latest.json`, `rules-latest.json`, Gitee API
  /// metadata) with bounded size, timeouts, and per-hop redirect validation.
  Future<SafeTextResponse> fetchText(
    Uri uri, {
    String? etag,
    int maxBytes = 5 * 1024 * 1024,
    Duration? timeout,
    Map<String, String> headers = const {},
  }) async {
    final effectiveTimeout = timeout ?? requestTimeout;
    final client = _clientFactory()..connectionTimeout = effectiveTimeout;
    try {
      final opened = await _openWithRedirects(
        client: client,
        initialUri: uri,
        timeout: effectiveTimeout,
        etag: etag,
        headers: headers,
      );
      final response = opened.response;
      final responseEtag = response.headers.value(HttpHeaders.etagHeader);

      if (response.statusCode == HttpStatus.notModified) {
        await response.drain<void>();
        return SafeTextResponse(
          statusCode: response.statusCode,
          finalUri: opened.finalUri,
          etag: responseEtag,
        );
      }

      if (response.contentLength > maxBytes) {
        await response.drain<void>();
        throw SafeHttpException(
          SafeHttpErrorKind.responseTooLarge,
          'Response exceeded max size ($maxBytes bytes)',
          statusCode: response.statusCode,
        );
      }

      final bytes = <int>[];
      await for (final chunk in response.timeout(effectiveTimeout)) {
        bytes.addAll(chunk);
        if (bytes.length > maxBytes) {
          throw SafeHttpException(
            SafeHttpErrorKind.responseTooLarge,
            'Response stream exceeded max size ($maxBytes bytes)',
            statusCode: response.statusCode,
          );
        }
      }

      final body = utf8.decode(bytes, allowMalformed: false);
      return SafeTextResponse(
        statusCode: response.statusCode,
        finalUri: opened.finalUri,
        body: body,
        etag: responseEtag,
      );
    } on SafeHttpException {
      rethrow;
    } on TimeoutException catch (e) {
      throw SafeHttpException(
        SafeHttpErrorKind.timeout,
        'Request timed out: $e',
      );
    } on Object catch (e) {
      throw SafeHttpException(
        SafeHttpErrorKind.network,
        'Network error: $e',
      );
    } finally {
      client.close(force: true);
    }
  }

  /// Streams a remote binary installer to [destinationPartFile] while computing
  /// its incremental SHA-256 digest and reporting progress.
  ///
  /// On ANY error or cancellation, [destinationPartFile] is deleted before
  /// rethrowing.
  Future<SafeFileDownloadResult> downloadFile(
    Uri uri, {
    required File destinationPartFile,
    int maxBytes = 512 * 1024 * 1024,
    DownloadCancellationToken? cancelToken,
    void Function(int receivedBytes, int? totalBytes)? onProgress,
  }) async {
    final client = _clientFactory()..connectionTimeout = requestTimeout;
    IOSink? sink;
    try {
      if (cancelToken?.isCancelled == true) {
        throw SafeHttpException(
          SafeHttpErrorKind.cancelled,
          'Download cancelled before start',
        );
      }

      final opened = await _openWithRedirects(
        client: client,
        initialUri: uri,
        timeout: requestTimeout,
      );
      final response = opened.response;

      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw SafeHttpException(
          SafeHttpErrorKind.httpStatus,
          'Unexpected HTTP ${response.statusCode} downloading installer',
          statusCode: response.statusCode,
        );
      }

      final totalBytes = response.contentLength >= 0
          ? response.contentLength
          : null;
      if (totalBytes != null && totalBytes > maxBytes) {
        await response.drain<void>();
        throw SafeHttpException(
          SafeHttpErrorKind.responseTooLarge,
          'Installer size ($totalBytes) exceeds maximum allowed ($maxBytes)',
        );
      }

      await destinationPartFile.parent.create(recursive: true);
      sink = destinationPartFile.openWrite();
      final hasher = Sha256Hasher();
      var received = 0;

      onProgress?.call(0, totalBytes);

      await for (final chunk in response.timeout(downloadIdleTimeout)) {
        if (cancelToken?.isCancelled == true) {
          throw SafeHttpException(
            SafeHttpErrorKind.cancelled,
            'Download cancelled by user',
          );
        }
        received += chunk.length;
        if (received > maxBytes) {
          throw SafeHttpException(
            SafeHttpErrorKind.responseTooLarge,
            'Installer stream exceeded maximum allowed size ($maxBytes)',
          );
        }
        hasher.add(chunk);
        sink.add(chunk);
        onProgress?.call(received, totalBytes);
      }

      await sink.flush();
      await sink.close();
      sink = null;

      return SafeFileDownloadResult(
        finalUri: opened.finalUri,
        bytesWritten: received,
        sha256Hex: hasher.finalizeHex(),
      );
    } on SafeHttpException {
      await _cleanupFailedSink(sink, destinationPartFile);
      rethrow;
    } on TimeoutException catch (e) {
      await _cleanupFailedSink(sink, destinationPartFile);
      throw SafeHttpException(
        SafeHttpErrorKind.timeout,
        'Download timed out: $e',
      );
    } on Object catch (e) {
      await _cleanupFailedSink(sink, destinationPartFile);
      throw SafeHttpException(
        SafeHttpErrorKind.network,
        'Download failed: $e',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<({HttpClientResponse response, Uri finalUri})> _openWithRedirects({
    required HttpClient client,
    required Uri initialUri,
    required Duration timeout,
    String? etag,
    Map<String, String> headers = const {},
  }) async {
    var currentUri = initialUri;
    for (var hop = 0; hop <= maxRedirects; hop++) {
      await securityPolicy.validate(currentUri);

      final request = await client.getUrl(currentUri).timeout(timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.userAgentHeader, userAgent);
      for (final entry in headers.entries) {
        request.headers.set(entry.key, entry.value);
      }
      if (hop == 0 && etag != null && etag.isNotEmpty) {
        request.headers.set(HttpHeaders.ifNoneMatchHeader, etag);
      }

      final response = await request.close().timeout(timeout);
      if (!_redirectStatuses.contains(response.statusCode)) {
        return (response: response, finalUri: currentUri);
      }

      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>();

      if (location == null || location.trim().isEmpty) {
        throw SafeHttpException(
          SafeHttpErrorKind.invalidRedirect,
          'HTTP ${response.statusCode} redirect missing Location header',
          statusCode: response.statusCode,
        );
      }

      if (hop == maxRedirects) {
        throw SafeHttpException(
          SafeHttpErrorKind.tooManyRedirects,
          'Exceeded maximum redirect hops ($maxRedirects)',
          statusCode: response.statusCode,
        );
      }

      final Uri nextUri;
      try {
        nextUri = currentUri.resolve(location.trim());
      } on FormatException {
        throw SafeHttpException(
          SafeHttpErrorKind.invalidRedirect,
          'Malformed redirect Location header',
          statusCode: response.statusCode,
        );
      }

      currentUri = nextUri;
    }

    throw SafeHttpException(
      SafeHttpErrorKind.tooManyRedirects,
      'Exceeded maximum redirect hops ($maxRedirects)',
    );
  }

  static Future<void> _cleanupFailedSink(IOSink? sink, File partFile) async {
    try {
      await sink?.close();
    } on Object catch (e) {
      appLogger.w(
        'Failed closing partial download sink: ${LogRedactor.redact('$e')}',
      );
    }
    try {
      if (await partFile.exists()) {
        await partFile.delete();
      }
    } on Object catch (e) {
      appLogger.w(
        'Failed deleting partial download file: ${LogRedactor.redact('$e')}',
      );
    }
  }
}
