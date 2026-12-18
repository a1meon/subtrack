import 'dart:async';
import 'dart:convert';
import 'dart:io'
    show
        HttpClient,
        HttpClientRequest,
        HttpClientResponse,
        HttpHeaders,
        HttpStatus,
        InternetAddress,
        SocketException,
        TlsException;

import 'package:flutter/foundation.dart';

import '../../app/system_proxy_http_overrides.dart';
import '../../data/repositories/direct_secret_vault.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/data_source.dart';
import '../../domain/entities/login_spec.dart';
import '../../domain/entities/quota_unit.dart';
import '../../domain/entities/read_channel.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/entities/subscription_snapshot.dart';
import '../../domain/value_objects/local_date.dart';
import '../../shared/app_logger.dart';
import '../reader_adapter.dart';
import 'ssrf_url_guard.dart';

/// Parsed fields of a standard VPN `Subscription-Userinfo` header
/// (`upload=...; download=...; total=...; expire=...`).
@immutable
class SubscriptionUserinfo {
  const SubscriptionUserinfo({
    this.upload,
    this.download,
    this.total,
    this.expire,
  });

  final int? upload;
  final int? download;
  final int? total;

  /// Unix timestamp in seconds (or 0 / null for permanent no-expiry traffic
  /// packs).
  final int? expire;

  /// Total bytes consumed (`upload + download`), or null when neither field
  /// was reported.
  int? get usedBytes {
    if (upload == null && download == null) return null;
    return (upload ?? 0) + (download ?? 0);
  }

  /// True when the subscription has no fixed expiration (`expire == null || 0`).
  bool get isNoExpiry => expire == null || expire! <= 0;

  /// UTC calendar expiry date when `expire > 0`, or `null` for permanent packs.
  LocalDate? get nextDueDate {
    final raw = expire;
    if (raw == null || raw <= 0) return null;
    // Accept both Unix seconds (~10 digits) and milliseconds (>= 12 digits).
    final millis = raw >= 100000000000 ? raw : raw * 1000;
    return LocalDate.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true),
    );
  }

  /// Case-insensitively parses `upload`, `download`, `total`, `expire` pairs
  /// from a `Subscription-Userinfo` header value. Returns `null` when none of
  /// the known numeric fields are present.
  static SubscriptionUserinfo? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    int? upload;
    int? download;
    int? total;
    int? expire;
    var foundAny = false;

    final matches = RegExp(
      r'\b(upload|download|total|expire)\s*=\s*([+-]?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)',
      caseSensitive: false,
    ).allMatches(raw);

    for (final m in matches) {
      final key = m.group(1)!.toLowerCase();
      final value = _parseNonNegativeInt(m.group(2)!);
      if (value == null) continue;
      foundAny = true;
      switch (key) {
        case 'upload':
          upload = value;
        case 'download':
          download = value;
        case 'total':
          total = value;
        case 'expire':
          expire = value;
      }
    }

    if (!foundAny) return null;
    return SubscriptionUserinfo(
      upload: upload,
      download: download,
      total: total,
      expire: expire,
    );
  }

  static int? _parseNonNegativeInt(String raw) {
    final asInt = int.tryParse(raw);
    if (asInt != null) return asInt >= 0 ? asInt : null;
    final asDouble = double.tryParse(raw);
    if (asDouble == null || !asDouble.isFinite || asDouble < 0) return null;
    return asDouble.round();
  }
}

/// L1 direct-read adapter for generic VPN subscription links
/// (docs/architecture.md §3.3, §16.15).
///
/// - Reads the user's private subscription URL exclusively from
///   [DirectSecretVault] (on-device Keychain, never synced).
/// - Validates `https://` + SSRF constraints on the initial URL and every
///   redirect hop. On direct connections this includes the addresses the host
///   resolves to, and a host that cannot be resolved is refused; behind a
///   system proxy only the host text is checked, because the proxy resolves it.
/// - Uses standard `HttpClient()` so global [SystemProxyHttpOverrides] apply.
/// - Sends `HEAD` first; falls back to `GET` reading headers and at most 4 KB
///   of body before aborting so full proxy node lists are never downloaded.
/// - Never logs or surfaces the subscription URL path/query tokens.
class VpnSubUrlReaderAdapter implements ReaderAdapter {
  VpnSubUrlReaderAdapter({
    required this.platformId,
    required this.secretVault,
    HttpClient Function()? httpClientFactory,
    Future<List<InternetAddress>> Function(String host)? hostLookup,
    bool Function(Uri uri)? isProxied,
    this.timeout = const Duration(seconds: 15),
    this.maxRedirects = 5,
    this.maxBodyBytes = 4096,
    @visibleForTesting this.allowInsecureLoopbackForTesting = false,
  }) : _httpClientFactory = httpClientFactory ?? HttpClient.new,
       _hostLookup = hostLookup ?? InternetAddress.lookup,
       _isProxied = isProxied ?? SystemProxyHttpOverrides.isProxied;

  @override
  final String platformId;

  final DirectSecretVault secretVault;
  final HttpClient Function() _httpClientFactory;
  final Future<List<InternetAddress>> Function(String host) _hostLookup;
  final bool Function(Uri uri) _isProxied;
  final Duration timeout;
  final int maxRedirects;
  final int maxBodyBytes;

  @visibleForTesting
  final bool allowInsecureLoopbackForTesting;

  static final String channelKey = ReadChannel.subUrl.wireValue;

  @override
  LoginSpec loginSpec(Account account) => LoginSpec(
    sessionKey: account.sessionKey,
    loginUrl: Uri.parse('https://subtrack.local/direct/sub_url'),
    allowedHosts: const [],
    isLoggedIn: (_) => false,
  );

  @override
  Future<void> logout(Account account) =>
      secretVault.deleteSecret(accountId: account.id, channel: channelKey);

  @override
  Future<ReadResult> read(Account account) async {
    final rawUrl = await secretVault.readSecret(
      accountId: account.id,
      channel: channelKey,
    );
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      return const ReadResult.needsLogin();
    }

    final check = SsrfUrlGuard.validateUrl(
      rawUrl,
      allowInsecureLoopback: allowInsecureLoopbackForTesting,
    );
    if (!check.isValid) {
      appLogger.w(
        'VPN sub_url [$platformId] rejected by URL guard: ${check.errorReason}',
      );
      return ReadResult.ruleError(
        stepId: 'sub_url_invalid',
        message: '订阅链接不合法：${check.errorReason}',
      );
    }

    final uri = check.uri!;
    final safeHost = SsrfUrlGuard.redactUriForLog(uri);

    final client = _httpClientFactory()..connectionTimeout = timeout;
    try {
      // 1. Prefer HEAD to fetch `Subscription-Userinfo` without downloading
      // the full subscription payload.
      final headOutcome = await _requestWithRedirects(
        client,
        uri: uri,
        method: 'HEAD',
        readBodyPrefix: false,
      );
      if (headOutcome.error != null) return headOutcome.error!;
      if (headOutcome.userinfo != null) {
        return _toReadOk(headOutcome.userinfo!, planName: headOutcome.planName);
      }

      // 2. Fallback to GET, stopping as soon as headers are received (or after
      // reading at most `maxBodyBytes` = 4 KB to check body fallback lines).
      final getOutcome = await _requestWithRedirects(
        client,
        uri: uri,
        method: 'GET',
        readBodyPrefix: true,
      );
      if (getOutcome.error != null) return getOutcome.error!;
      if (getOutcome.userinfo != null) {
        return _toReadOk(getOutcome.userinfo!, planName: getOutcome.planName);
      }

      appLogger.w(
        'VPN sub_url [$platformId] ($safeHost) missing Subscription-Userinfo',
      );
      return const ReadResult.ruleError(
        stepId: 'sub_url_missing_userinfo',
        message: '该订阅链接未返回流量与到期信息（缺少 Subscription-Userinfo 响应头）',
      );
    } on TimeoutException {
      appLogger.w('VPN sub_url [$platformId] ($safeHost) timed out');
      return const ReadResult.ruleError(
        stepId: 'sub_url_network_error',
        message: '订阅链接请求超时，请检查网络或系统代理设置',
      );
    } on SocketException {
      appLogger.w('VPN sub_url [$platformId] ($safeHost) socket error');
      return const ReadResult.ruleError(
        stepId: 'sub_url_network_error',
        message: '无法连接订阅服务器，请检查网络或系统代理设置',
      );
    } on TlsException {
      appLogger.w('VPN sub_url [$platformId] ($safeHost) TLS handshake failed');
      return const ReadResult.ruleError(
        stepId: 'sub_url_network_error',
        message: '订阅服务器 HTTPS 证书校验失败',
      );
    } on Object {
      appLogger.w('VPN sub_url [$platformId] ($safeHost) unexpected error');
      return const ReadResult.ruleError(
        stepId: 'sub_url_network_error',
        message: '订阅链接读取失败，请稍后重试',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<_FetchOutcome> _requestWithRedirects(
    HttpClient client, {
    required Uri uri,
    required String method,
    required bool readBodyPrefix,
  }) async {
    var current = uri;
    for (var hop = 0; hop <= maxRedirects; hop++) {
      final blocked = await _checkResolvedAddresses(current);
      if (blocked != null) return _FetchOutcome(error: blocked);

      final HttpClientRequest request = await client
          .openUrl(method, current)
          .timeout(timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.userAgentHeader, 'SubTrack/2.0');
      request.headers.set(HttpHeaders.acceptHeader, '*/*');

      final response = await request.close().timeout(timeout);
      final status = response.statusCode;

      if (_isRedirectStatus(status)) {
        await _abortBody(response);
        final location = response.headers.value(HttpHeaders.locationHeader);
        if (location == null || location.trim().isEmpty) {
          return const _FetchOutcome(
            error: ReadResult.ruleError(
              stepId: 'sub_url_redirect_error',
              message: '订阅链接重定向无效',
            ),
          );
        }
        final resolved = current.resolve(location.trim());
        final guard = SsrfUrlGuard.validateUri(
          resolved,
          allowInsecureLoopback: allowInsecureLoopbackForTesting,
        );
        if (!guard.isValid) {
          appLogger.w(
            'VPN sub_url [$platformId] redirect blocked: ${guard.errorReason}',
          );
          return _FetchOutcome(
            error: ReadResult.ruleError(
              stepId: 'sub_url_invalid',
              message: '订阅链接重定向目标不合法：${guard.errorReason}',
            ),
          );
        }
        current = guard.uri!;
        continue;
      }

      final planName = _parseContentDispositionFilename(
        response.headers.value('content-disposition'),
      );
      final headerValue = response.headers.value('subscription-userinfo');
      final headerParsed = SubscriptionUserinfo.tryParse(headerValue);

      if (headerParsed != null) {
        await _abortBody(response);
        return _FetchOutcome(userinfo: headerParsed, planName: planName);
      }

      if (!readBodyPrefix) {
        await _abortBody(response);
        // For HEAD: 401/403 is definitive auth error; other non-2xx (e.g.
        // 405 Method Not Allowed) lets caller fall back to GET.
        if (status == HttpStatus.unauthorized ||
            status == HttpStatus.forbidden) {
          return const _FetchOutcome(
            error: ReadResult.ruleError(
              stepId: 'sub_url_unauthorized',
              message: '订阅链接无效或已失效，请更新订阅链接',
            ),
          );
        }
        return const _FetchOutcome();
      }

      // GET path: abort immediately on HTTP error or read at most 4 KB.
      if (status == HttpStatus.unauthorized || status == HttpStatus.forbidden) {
        await _abortBody(response);
        return const _FetchOutcome(
          error: ReadResult.ruleError(
            stepId: 'sub_url_unauthorized',
            message: '订阅链接无效或已失效，请更新订阅链接',
          ),
        );
      }
      if (status == HttpStatus.tooManyRequests) {
        await _abortBody(response);
        return const _FetchOutcome(
          error: ReadResult.ruleError(
            stepId: 'sub_url_rate_limited',
            message: '订阅链接请求过于频繁，请稍后重试',
          ),
        );
      }
      if (status < 200 || status >= 300) {
        await _abortBody(response);
        return _FetchOutcome(
          error: ReadResult.ruleError(
            stepId: 'sub_url_http_error',
            message: '订阅服务器返回异常（HTTP $status）',
          ),
        );
      }

      final prefixBytes = await _readUpToBytes(response, maxBodyBytes);
      final fallback = _parseBodyFallback(prefixBytes);
      return _FetchOutcome(userinfo: fallback, planName: planName);
    }

    return const _FetchOutcome(
      error: ReadResult.ruleError(
        stepId: 'sub_url_redirect_error',
        message: '订阅链接重定向次数过多',
      ),
    );
  }

  /// Refuses [uri] when any address its host resolves to is not public, or
  /// when it does not resolve. IP literals were already judged by
  /// [SsrfUrlGuard], and proxied hosts are resolved by the proxy.
  ///
  /// Accepted limits:
  /// - [HttpClient] resolves the host again when connecting and the connection
  ///   is not pinned to the checked address, so DNS may change in between.
  ///   Every hop is HTTPS with the certificate validated for the host name.
  /// - [SystemProxyHttpOverrides.findProxy] returns `PROXY ...; DIRECT`: if the
  ///   proxy is unreachable, Dart connects directly without this check, as it
  ///   does for the updater.
  /// - A VPN app in TUN mode that answers DNS with fake IPv6 addresses from
  ///   `fc00::/7` gets valid links refused. Do not relax this to "one public
  ///   address is enough"; the connection may use any of the addresses.
  Future<ReadResult?> _checkResolvedAddresses(Uri uri) async {
    final host = uri.host;
    if (InternetAddress.tryParse(host) != null) return null;
    if (_isProxied(uri)) return null;

    List<InternetAddress> addresses;
    try {
      addresses = await _hostLookup(host).timeout(timeout);
    } on Object {
      addresses = const [];
    }
    if (addresses.isEmpty) {
      appLogger.w('VPN sub_url [$platformId] host lookup failed');
      return const ReadResult.ruleError(
        stepId: 'sub_url_network_error',
        message: '无法解析订阅服务器地址，请检查网络或订阅链接',
      );
    }
    if (addresses.any(SsrfUrlGuard.isForbiddenAddress)) {
      appLogger.w(
        'VPN sub_url [$platformId] host resolves to a non-public address',
      );
      return const ReadResult.ruleError(
        stepId: 'sub_url_invalid',
        message: '订阅链接不合法：域名指向本地或内网地址',
      );
    }
    return null;
  }

  Future<void> _abortBody(HttpClientResponse response) async {
    try {
      final sub = response.listen((_) {}, onError: (_) {});
      await sub.cancel();
    } on Object {
      // Best-effort abort.
    }
  }

  /// Reads at most [maxBytes] from [response] and cancels the subscription
  /// immediately so full node lists are never downloaded.
  Future<List<int>> _readUpToBytes(
    HttpClientResponse response,
    int maxBytes,
  ) async {
    final buffer = <int>[];
    final completer = Completer<List<int>>();
    late final StreamSubscription<List<int>> sub;
    sub = response.listen(
      (chunk) {
        final remaining = maxBytes - buffer.length;
        if (remaining <= 0) return;
        if (chunk.length <= remaining) {
          buffer.addAll(chunk);
        } else {
          buffer.addAll(chunk.sublist(0, remaining));
        }
        if (buffer.length >= maxBytes && !completer.isCompleted) {
          completer.complete(buffer);
          unawaited(sub.cancel());
        }
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete(buffer);
      },
      onError: (_) {
        if (!completer.isCompleted) completer.complete(buffer);
      },
      cancelOnError: true,
    );
    return completer.future.timeout(
      timeout,
      onTimeout: () {
        unawaited(sub.cancel());
        return buffer;
      },
    );
  }

  /// Attempts to parse fallback userinfo embedded in the first 4 KB of the
  /// response body (e.g. `# Subscription-Userinfo: upload=...` or
  /// `upload=...; download=...; total=...; expire=...` comment/header line,
  /// optionally base64-encoded).
  static SubscriptionUserinfo? _parseBodyFallback(List<int> prefixBytes) {
    if (prefixBytes.isEmpty) return null;
    final text = utf8.decode(prefixBytes, allowMalformed: true);
    final direct = SubscriptionUserinfo.tryParse(text);
    if (direct != null) return direct;

    // Some airports return base64-encoded plain text whose first line embeds
    // `STATUS=...` or `upload=...; download=...; total=...; expire=...`.
    final compact = text.replaceAll(RegExp(r'\s+'), '');
    if (compact.length >= 16 &&
        RegExp(r'^[A-Za-z0-9+/=_-]+$').hasMatch(compact)) {
      try {
        final padded = compact.padRight((compact.length + 3) ~/ 4 * 4, '=');
        final decoded = utf8.decode(
          base64Decode(padded.replaceAll('-', '+').replaceAll('_', '/')),
          allowMalformed: true,
        );
        return SubscriptionUserinfo.tryParse(decoded);
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  static ReadResult _toReadOk(SubscriptionUserinfo info, {String? planName}) =>
      ReadResult.ok(
        SubscriptionSnapshot(
          planName: planName,
          nextDueDate: info.nextDueDate,
          source: DataSource.subUrl,
          noExpiry: info.isNoExpiry,
          quotaUnit: QuotaUnit.bytes,
          quotaUsed: info.usedBytes,
          quotaTotal: info.total,
        ),
      );

  static bool _isRedirectStatus(int status) =>
      status == HttpStatus.movedPermanently ||
      status == HttpStatus.found ||
      status == HttpStatus.seeOther ||
      status == HttpStatus.temporaryRedirect ||
      status == HttpStatus.permanentRedirect;

  static String? _parseContentDispositionFilename(String? header) {
    if (header == null || header.trim().isEmpty) return null;
    final starMatch = RegExp(r"filename\*\s*=\s*(?:UTF-8''|utf-8'')([^;\r\n]+)")
        .firstMatch(header);
    if (starMatch != null) {
      try {
        final decoded = Uri.decodeComponent(starMatch.group(1)!.trim());
        if (decoded.isNotEmpty) return _stripConfigExtension(decoded);
      } on ArgumentError {
        // Ignore malformed percent-encoding.
      }
    }
    final plainMatch = RegExp(
      r'filename\s*=\s*"?([^";\r\n]+)"?',
      caseSensitive: false,
    ).firstMatch(header);
    if (plainMatch != null) {
      final name = plainMatch.group(1)!.trim();
      if (name.isNotEmpty) return _stripConfigExtension(name);
    }
    return null;
  }

  static String _stripConfigExtension(String filename) => filename
      .replaceFirst(RegExp(r'\.(?:ya?ml|conf|txt)$', caseSensitive: false), '')
      .trim();
}

class _FetchOutcome {
  const _FetchOutcome({this.userinfo, this.planName, this.error});

  final SubscriptionUserinfo? userinfo;
  final String? planName;
  final ReadResult? error;
}
