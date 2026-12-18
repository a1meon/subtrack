import 'dart:async';
import 'dart:convert';
import 'dart:io'
    show HttpClient, HttpHeaders, HttpStatus, SocketException, TlsException;

import 'package:flutter/foundation.dart';

import '../../data/repositories/direct_secret_vault.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/data_source.dart';
import '../../domain/entities/login_spec.dart';
import '../../domain/entities/quota_unit.dart';
import '../../domain/entities/read_channel.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/entities/subscription_snapshot.dart';
import '../../shared/app_logger.dart';
import '../reader_adapter.dart';

/// Machine-readable error categories for DeepSeek API balance reads.
enum DeepSeekErrorKind {
  unauthorized('deepseek_auth_invalid'),
  rateLimited('deepseek_rate_limited'),
  network('deepseek_network_error'),
  httpError('deepseek_http_error'),
  invalidResponse('deepseek_invalid_response');

  const DeepSeekErrorKind(this.code);

  /// Stable redacted `ReadRuleError.stepId` code.
  final String code;
}

/// Parsed response from `GET https://api.deepseek.com/user/balance`.
@immutable
class DeepSeekBalanceInfo {
  const DeepSeekBalanceInfo({
    required this.isAvailable,
    required this.currency,
    required this.totalBalanceMinor,
    this.grantedBalanceMinor,
    this.toppedUpBalanceMinor,
  });

  final bool isAvailable;

  /// 3-letter uppercase ISO 4217 currency code (e.g. `CNY`, `USD`).
  final String currency;

  /// Non-negative total balance in minor units (fen / cents).
  final int totalBalanceMinor;
  final int? grantedBalanceMinor;
  final int? toppedUpBalanceMinor;

  /// Parses DeepSeek `/user/balance` JSON payload using exact integer math.
  /// Returns `null` when the payload is malformed or contains no valid
  /// `balance_infos` entry.
  static DeepSeekBalanceInfo? tryParseJson(String rawBody) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawBody);
    } on Object {
      return null;
    }
    if (decoded is! Map<String, Object?>) return null;

    final rawAvailable = decoded['is_available'];
    if (rawAvailable is! bool) return null;

    final rawInfos = decoded['balance_infos'];
    if (rawInfos is! List || rawInfos.isEmpty) return null;

    final parsed = <DeepSeekBalanceInfo>[];
    for (final item in rawInfos) {
      if (item is! Map<String, Object?>) continue;
      final rawCurrency = item['currency'];
      if (rawCurrency is! String) continue;
      final currency = rawCurrency.trim().toUpperCase();
      if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) continue;

      final totalMinor = parseDecimalMinorUnitsClamped(item['total_balance']);
      if (totalMinor == null) continue;

      parsed.add(
        DeepSeekBalanceInfo(
          isAvailable: rawAvailable,
          currency: currency,
          totalBalanceMinor: totalMinor,
          grantedBalanceMinor: parseDecimalMinorUnitsClamped(
            item['granted_balance'],
          ),
          toppedUpBalanceMinor: parseDecimalMinorUnitsClamped(
            item['topped_up_balance'],
          ),
        ),
      );
    }
    if (parsed.isEmpty) return null;

    // Prefer a positive-balance entry (CNY first if multiple positive entries),
    // otherwise fall back to the first parsed entry.
    final nonZero = parsed.where((e) => e.totalBalanceMinor > 0).toList();
    if (nonZero.isNotEmpty) {
      for (final e in nonZero) {
        if (e.currency == 'CNY') return e;
      }
      return nonZero.first;
    }
    return parsed.first;
  }

  /// Parses a decimal string or number (e.g. `"123.45"`, `"0.5"`, `"-1.20"`)
  /// into non-negative minor units without floating-point rounding drift.
  /// Negative values (overdrafts) are clamped to `0` to preserve DB
  /// `quota_total >= 0` invariants.
  static int? parseDecimalMinorUnitsClamped(Object? raw) {
    if (raw == null) return null;
    final text = raw.toString().replaceAll(',', '').trim();
    if (text.isEmpty) return null;
    final match = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$').firstMatch(text);
    if (match == null) return null;
    final sign = match.group(1);
    if (sign == '-') return 0;
    final whole = int.tryParse(match.group(2)!);
    if (whole == null) return null;
    final fracRaw = match.group(3) ?? '';
    final fracPadded = '${fracRaw}00';
    final frac = int.tryParse(fracPadded.substring(0, 2));
    if (frac == null) return null;
    // Round half-up on the 3rd decimal digit when present.
    final roundUp = fracRaw.length >= 3 && (int.tryParse(fracRaw[2]) ?? 0) >= 5
        ? 1
        : 0;
    return whole * 100 + frac + roundUp;
  }
}

/// L1 direct-read adapter for DeepSeek API prepaid balance
/// (`GET https://api.deepseek.com/user/balance`, docs/architecture.md §3.3,
/// §16.15).
///
/// - Reads the API key exclusively from [DirectSecretVault] (local OS Keychain,
///   never synced to Supabase).
/// - Uses standard `HttpClient()` so global [SystemProxyHttpOverrides] apply.
/// - Never logs or includes the API key (or any prefix/suffix) in errors/logs.
class DeepSeekBalanceReaderAdapter implements ReaderAdapter {
  DeepSeekBalanceReaderAdapter({
    required this.secretVault,
    this.platformId = 'deepseek',
    Uri? endpoint,
    HttpClient Function()? httpClientFactory,
    this.timeout = const Duration(seconds: 15),
  }) : _endpoint = endpoint ?? defaultEndpoint,
       _httpClientFactory = httpClientFactory ?? HttpClient.new;

  static final Uri defaultEndpoint = Uri.parse(
    'https://api.deepseek.com/user/balance',
  );

  static final String channelKey = ReadChannel.apiKey.wireValue;

  @override
  final String platformId;

  final DirectSecretVault secretVault;
  final Uri _endpoint;
  final HttpClient Function() _httpClientFactory;
  final Duration timeout;

  @override
  LoginSpec loginSpec(Account account) => LoginSpec(
    sessionKey: account.sessionKey,
    loginUrl: Uri.parse('https://platform.deepseek.com/api_keys'),
    allowedHosts: const ['platform.deepseek.com'],
    isLoggedIn: (_) => false,
  );

  @override
  Future<void> logout(Account account) =>
      secretVault.deleteSecret(accountId: account.id, channel: channelKey);

  @override
  Future<ReadResult> read(Account account) async {
    final apiKey = await secretVault.readSecret(
      accountId: account.id,
      channel: channelKey,
    );
    if (apiKey == null || apiKey.trim().isEmpty) {
      return const ReadResult.needsLogin();
    }

    final client = _httpClientFactory()..connectionTimeout = timeout;
    try {
      final request = await client.getUrl(_endpoint).timeout(timeout);
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer ${apiKey.trim()}',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.userAgentHeader, 'SubTrack/2.0');

      final response = await request.close().timeout(timeout);
      final status = response.statusCode;

      if (status == HttpStatus.unauthorized || status == HttpStatus.forbidden) {
        await response.drain<void>();
        appLogger.w('DeepSeek balance read rejected with HTTP $status');
        return ReadResult.ruleError(
          stepId: DeepSeekErrorKind.unauthorized.code,
          message: 'DeepSeek API Key 无效或已失效，请重新配置',
        );
      }
      if (status == HttpStatus.tooManyRequests) {
        await response.drain<void>();
        appLogger.w('DeepSeek balance read rate limited (HTTP 429)');
        return ReadResult.ruleError(
          stepId: DeepSeekErrorKind.rateLimited.code,
          message: 'DeepSeek API 请求过于频繁，请稍后重试',
        );
      }
      if (status != HttpStatus.ok) {
        await response.drain<void>();
        appLogger.w('DeepSeek balance read failed with HTTP $status');
        return ReadResult.ruleError(
          stepId: DeepSeekErrorKind.httpError.code,
          message: 'DeepSeek 服务返回异常（HTTP $status）',
        );
      }

      final body = await utf8.decodeStream(response).timeout(timeout);
      final info = DeepSeekBalanceInfo.tryParseJson(body);
      if (info == null) {
        appLogger.w('DeepSeek balance payload could not be parsed');
        return ReadResult.ruleError(
          stepId: DeepSeekErrorKind.invalidResponse.code,
          message: 'DeepSeek 余额响应格式无法解析',
        );
      }

      return ReadResult.ok(
        SubscriptionSnapshot(
          planName: info.isAvailable ? 'API 余额' : 'API 余额（已耗尽）',
          source: DataSource.apiKey,
          noExpiry: true,
          quotaUnit: QuotaUnit.balanceMinor,
          quotaUsed: null,
          quotaTotal: info.totalBalanceMinor,
          quotaCurrency: info.currency,
        ),
      );
    } on TimeoutException {
      appLogger.w('DeepSeek balance read timed out');
      return ReadResult.ruleError(
        stepId: DeepSeekErrorKind.network.code,
        message: '连接 DeepSeek 超时，请检查网络或系统代理设置',
      );
    } on SocketException {
      appLogger.w('DeepSeek balance read failed: socket error');
      return ReadResult.ruleError(
        stepId: DeepSeekErrorKind.network.code,
        message: '无法连接 DeepSeek 服务，请检查网络或系统代理设置',
      );
    } on TlsException {
      appLogger.w('DeepSeek balance read failed: TLS error');
      return ReadResult.ruleError(
        stepId: DeepSeekErrorKind.network.code,
        message: 'DeepSeek HTTPS 证书校验失败',
      );
    } on Object {
      appLogger.w('DeepSeek balance read failed with unexpected error');
      return ReadResult.ruleError(
        stepId: DeepSeekErrorKind.network.code,
        message: 'DeepSeek 余额读取失败，请稍后重试',
      );
    } finally {
      client.close(force: true);
    }
  }
}
