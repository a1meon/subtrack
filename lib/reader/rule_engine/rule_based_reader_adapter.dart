import 'dart:async';

import 'package:flutter/services.dart';

import '../../domain/entities/account.dart';
import '../../domain/entities/login_spec.dart';
import '../../domain/entities/quota_unit.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/entities/subscription_snapshot.dart';
import '../../shared/app_logger.dart';
import '../../shared/log_redactor.dart';
import '../../shared/secret.dart';
import '../reader_adapter.dart';
import 'reader_rule.dart';
import 'step_executor.dart';

/// Interprets a declarative [ReaderRule] (docs/architecture.md §3.3, §6)
/// through a [StepExecutor] (in production, `SessionWebViewClient.runSteps`).
class RuleBasedReaderAdapter implements ReaderAdapter {
  RuleBasedReaderAdapter({required this.rule, required this.executor});

  final ReaderRule rule;
  final StepExecutor executor;

  @override
  String get platformId => rule.platformId;

  @override
  LoginSpec loginSpec(Account account) => LoginSpec(
    sessionKey: account.sessionKey,
    loginUrl: rule.login.url,
    allowedHosts: rule.allowedHosts,
    isLoggedIn: rule.matchesLoggedInUrl,
  );

  @override
  Future<void> logout(Account account) => executor.clear(account.sessionKey);

  @override
  Future<ReadResult> read(Account account) async {
    final Map<String, Object?> rawResults;
    try {
      rawResults = await executor.runSteps(
        account.sessionKey,
        rule.steps,
        allowedHosts: rule.allowedHosts,
      );
    } on PlatformException catch (e) {
      return _mapPlatformException(e);
    } on Object catch (e) {
      final msg = LogRedactor.redact('Reader execution failed: $e');
      appLogger.w('Reader [${rule.platformId}] error: $msg');
      return ReadResult.ruleError(stepId: '', message: msg);
    }

    final stepResults = _sanitizeStepResults(rawResults);
    // Empty HTML selectors and missing JSON fields can also match legacy
    // "no subscription" predicates. Require at least one populated field.
    if (!stepResults.values
        .expand((step) => step.entries)
        // Who is signed in says nothing about a subscription.
        .where((field) => field.key != 'accountName')
        .map((field) => field.value)
        .any(
          (value) =>
              value is num ||
              value is bool ||
              value is String && value.trim().isNotEmpty,
        )) {
      return const ReadResult.ruleError(stepId: '', message: '未读到可确认的订阅信息');
    }
    if (rule.output.noSubscriptionWhen?.evaluate(stepResults) == true) {
      return const ReadResult.noSubscription();
    }

    final planName = rule.output.planName?.evalString(stepResults);
    final nextDueDate = rule.output.nextDueDate?.evalLocalDate(stepResults);
    final autoRenew = rule.output.autoRenew?.evalBool(stepResults);
    var priceMinor = rule.output.priceMinor?.evalInt(stepResults);
    var currency = rule.output.currency?.evalCurrency(stepResults);

    // Maintain Subscription's invariant: priceMinor and currency are either
    // both valid or both null (§3.1).
    if (priceMinor == null ||
        priceMinor < 0 ||
        currency == null ||
        currency.length != 3) {
      priceMinor = null;
      currency = null;
    }

    var quotaUnit = rule.output.quotaUnit?.evalQuotaUnit(stepResults);
    var quotaUsed = rule.output.quotaUsed?.evalInt(stepResults);
    var quotaTotal = rule.output.quotaTotal?.evalInt(stepResults);
    var quotaCurrency = rule.output.quotaCurrency?.evalCurrency(stepResults);

    // Maintain Subscription's V2 quota 4-tuple invariant (§3.2, 0002 SQL).
    if (!Subscription.hasValidQuota(
      quotaUnit,
      quotaUsed,
      quotaTotal,
      quotaCurrency,
    )) {
      quotaUnit = null;
      quotaUsed = null;
      quotaTotal = null;
      quotaCurrency = null;
    }

    var noExpiry = rule.output.noExpiry?.evalBool(stepResults);
    if (noExpiry == null &&
        quotaUnit == QuotaUnit.bytes &&
        nextDueDate == null &&
        quotaTotal != null) {
      noExpiry = true;
    }

    // An empty or structurally unexpected public response is not a subscription.
    if ((planName?.trim().isEmpty ?? true) &&
        nextDueDate == null &&
        priceMinor == null &&
        quotaUsed == null &&
        quotaTotal == null) {
      return const ReadResult.ruleError(stepId: '', message: '未读到可确认的订阅信息');
    }
    return ReadResult.ok(
      SubscriptionSnapshot(
        planName: planName,
        accountName: rule.output.accountName?.evalString(stepResults),
        nextDueDate: nextDueDate,
        autoRenew: autoRenew,
        priceMinor: priceMinor,
        currency: currency,
        noExpiry: noExpiry,
        quotaUnit: quotaUnit,
        quotaUsed: quotaUsed,
        quotaTotal: quotaTotal,
        quotaCurrency: quotaCurrency,
      ),
    );
  }

  /// Defense-in-depth: strips any field marked `sensitive` by the rule or
  /// matching [isSensitiveFieldName], even if a non-native executor returned
  /// it. Sensitive values are wrapped in [Secret] and immediately dropped so
  /// they never reach logs or outputs.
  Map<String, Map<String, Object?>> _sanitizeStepResults(
    Map<String, Object?> rawResults,
  ) {
    final clean = <String, Map<String, Object?>>{};
    for (final entry in rawResults.entries) {
      final stepId = entry.key;
      final value = entry.value;
      if (value is! Map) continue;
      final hidden = rule.sensitiveFieldsByStep[stepId] ?? const <String>{};
      clean[stepId] = _sanitizeMap(value, hidden);
    }
    return clean;
  }

  static Map<String, Object?> _sanitizeMap(
    Map<Object?, Object?> input,
    Set<String> hidden,
  ) {
    final out = <String, Object?>{};
    for (final field in input.entries) {
      final key = field.key.toString();
      final Object? v = field.value;
      if (hidden.contains(key) || isSensitiveFieldName(key)) {
        if (v != null) Secret<Object>(v);
        continue;
      }
      out[key] = _sanitizeValue(v);
    }
    return out;
  }

  static Object? _sanitizeValue(Object? value) {
    if (value is Map) return _sanitizeMap(value, const <String>{});
    if (value is List) return [for (final item in value) _sanitizeValue(item)];
    return value;
  }

  /// Some sites answer signed-out visitors with 200 and an empty session
  /// (ChatGPT: `{}`), so the next step finds no token to send. That is a
  /// missing login, not a broken rule.
  bool _missesSessionToken(PlatformException e) {
    if (e.code != 'templateError') return false;
    final match = RegExp(r'missing[^{]*\{\{([\w-]+)\.([\w-]+)\}\}')
        .firstMatch(e.message ?? '');
    return match != null &&
        (rule.sensitiveFieldsByStep[match[1]]?.contains(match[2]) ?? false);
  }

  ReadResult _mapPlatformException(PlatformException e) {
    var stepId = '';
    int? status;
    final details = e.details;
    if (details is Map) {
      final rawStep = details['stepId'];
      if (rawStep is String) stepId = rawStep;
      final rawStatus = details['status'];
      if (rawStatus is int) status = rawStatus;
    }

    if (e.code == 'needsLogin' || _missesSessionToken(e)) {
      appLogger.i(
        'Reader [${rule.platformId}] requires login at step "$stepId"',
      );
      return const ReadResult.needsLogin();
    }

    if (e.code == 'timeout') {
      final safeMessage = LogRedactor.redact(
        'Reader [${rule.platformId}] timed out at step "$stepId": '
        '${e.message ?? 'timeout'}',
      );
      appLogger.w(safeMessage);
      throw TimeoutException(safeMessage);
    }

    final statusSuffix = status == null ? '' : ' (HTTP $status)';
    final rawMessage = '${e.code}: ${e.message ?? 'step failed'}$statusSuffix';
    final safeMessage = LogRedactor.redact(rawMessage);
    appLogger.w(
      'Reader [${rule.platformId}] failed at step "$stepId": $safeMessage',
    );
    return ReadResult.ruleError(stepId: stepId, message: safeMessage);
  }
}
