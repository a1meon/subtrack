import 'dart:convert';

import '../../domain/entities/quota_unit.dart';
import '../../domain/value_objects/local_date.dart';
import '../../shared/log_redactor.dart';
import 'host_allowlist.dart';

/// Thrown when a reader rule JSON violates schema v1 or security invariants.
class RuleFormatException implements Exception {
  RuleFormatException(String message) : message = LogRedactor.redact(message);

  final String message;

  @override
  String toString() => 'RuleFormatException: $message';
}

/// Parsed and validated declarative reader rule (docs/architecture.md §3.3, §6).
class ReaderRule {
  ReaderRule._({
    required this.schema,
    required this.platformId,
    required this.version,
    required this.minAppVersion,
    required this.hostAllowlist,
    required this.login,
    required this.steps,
    required this.sensitiveFieldsByStep,
    required this.output,
    required this.signature,
    required this.unverifiedFields,
  });

  final int schema;
  final String platformId;
  final int version;
  final String? minAppVersion;
  final HostAllowlist hostAllowlist;
  final RuleLogin login;
  final List<Map<String, Object?>> steps;
  final Map<String, Set<String>> sensitiveFieldsByStep;
  final RuleOutput output;
  final String? signature;
  final List<String> unverifiedFields;

  List<String> get allowedHosts => hostAllowlist.entries;

  /// Legacy rule hint only. Never treat a redirect as authentication.
  bool matchesLoggedInUrl(Uri url) {
    if (!hostAllowlist.allows(url)) return false;
    String route(Uri uri) {
      final path = uri.normalizePath().path.replaceFirst(RegExp(r'/+$'), '');
      if (path.isEmpty && uri.fragment.startsWith('/')) {
        return uri.fragment.split('?').first.replaceFirst(RegExp(r'/+$'), '');
      }
      return path;
    }

    final candidate = route(url);
    return candidate.isNotEmpty &&
        candidate != route(login.url) &&
        login.loggedInPattern.hasMatch(url.toString());
  }

  /// Whether this rule can run on [appVersion] (`major.minor.patch`).
  bool isCompatibleWithApp(String appVersion) {
    final min = minAppVersion;
    if (min == null || min.isEmpty) return true;
    return _compareSemver(appVersion, min) >= 0;
  }

  /// Parses and validates a raw JSON rule string.
  static ReaderRule parseJsonString(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on Object {
      throw RuleFormatException('Rule is not valid JSON');
    }
    if (decoded is! Map<String, Object?>) {
      throw RuleFormatException('Rule root must be a JSON object');
    }
    return ReaderRule.fromJson(decoded);
  }

  /// Parses and validates a decoded JSON map.
  factory ReaderRule.fromJson(Map<String, Object?> json) {
    final schema = json['schema'];
    if (schema is! int || (schema != 1 && schema != 2)) {
      throw RuleFormatException('Unsupported rule schema: $schema');
    }

    final platformId = _requireNonEmptyString(json['platformId'], 'platformId');
    final version = json['version'];
    if (version is! int || version < 1) {
      throw RuleFormatException('version must be a positive integer');
    }

    final rawMinApp = json['minAppVersion'];
    String? minAppVersion;
    if (rawMinApp != null) {
      if (rawMinApp is! String || _parseSemver(rawMinApp) == null) {
        throw RuleFormatException('minAppVersion must be semver x.y.z');
      }
      minAppVersion = rawMinApp;
    }

    final rawHosts = json['allowedHosts'];
    if (rawHosts is! List || rawHosts.isEmpty) {
      throw RuleFormatException('allowedHosts must be a non-empty list');
    }
    final hosts = <String>[];
    for (final entry in rawHosts) {
      if (entry is! String || entry.trim().isEmpty) {
        throw RuleFormatException('allowedHosts entries must be strings');
      }
      final validated = _validateAllowedHostEntry(entry);
      hosts.add(validated);
    }
    final allowlist = HostAllowlist(hosts);
    if (allowlist.isEmpty) {
      throw RuleFormatException('allowedHosts has no valid entries');
    }

    final login = RuleLogin.fromJson(json['login'], allowlist);

    final rawSteps = json['steps'];
    if (rawSteps is! List) {
      throw RuleFormatException('steps must be a list');
    }
    final validatedSteps = <Map<String, Object?>>[];
    final seenStepIds = <String>{};
    final sensitiveByStep = <String, Set<String>>{};

    for (final rawStep in rawSteps) {
      if (rawStep is! Map<String, Object?>) {
        throw RuleFormatException('each step must be an object');
      }
      final step = _validateStep(
        rawStep,
        allowlist: allowlist,
        seenStepIds: seenStepIds,
        sensitiveByStep: sensitiveByStep,
      );
      validatedSteps.add(step);
    }

    final output = RuleOutput.fromJson(
      json['output'],
      seenStepIds: seenStepIds,
      sensitiveByStep: sensitiveByStep,
    );

    final rawSig = json['signature'];
    if (rawSig != null && rawSig is! String) {
      throw RuleFormatException('signature must be a string when present');
    }

    final unverified = <String>[];
    final rawUnverified = json['unverifiedFields'];
    if (rawUnverified is List) {
      for (final item in rawUnverified) {
        if (item is String && item.trim().isNotEmpty) {
          unverified.add(item.trim());
        }
      }
    }

    return ReaderRule._(
      schema: schema,
      platformId: platformId,
      version: version,
      minAppVersion: minAppVersion,
      hostAllowlist: allowlist,
      login: login,
      steps: List.unmodifiable(validatedSteps),
      sensitiveFieldsByStep: {
        for (final e in sensitiveByStep.entries)
          e.key: Set.unmodifiable(e.value),
      },
      output: output,
      signature: rawSig as String?,
      unverifiedFields: List.unmodifiable(unverified),
    );
  }
}

/// Login section of a [ReaderRule].
class RuleLogin {
  const RuleLogin({
    required this.url,
    required this.loggedInUrlMatches,
    required this.loggedInPattern,
  });

  final Uri url;
  final String loggedInUrlMatches;
  final RegExp loggedInPattern;

  factory RuleLogin.fromJson(Object? raw, HostAllowlist allowlist) {
    if (raw is! Map<String, Object?>) {
      throw RuleFormatException('login must be an object');
    }
    final urlText = _requireNonEmptyString(raw['url'], 'login.url');
    final uri = Uri.tryParse(urlText);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        !allowlist.allows(uri)) {
      throw RuleFormatException(
        'login.url must be an https URL inside allowedHosts',
      );
    }
    final loggedInWhen = raw['loggedInWhen'];
    if (loggedInWhen is! Map<String, Object?>) {
      throw RuleFormatException('login.loggedInWhen must be an object');
    }
    final patternText = _requireNonEmptyString(
      loggedInWhen['urlMatches'],
      'login.loggedInWhen.urlMatches',
    );
    final RegExp regex;
    try {
      regex = RegExp(patternText);
    } on FormatException {
      throw RuleFormatException('login.loggedInWhen.urlMatches invalid regex');
    }
    return RuleLogin(
      url: uri,
      loggedInUrlMatches: patternText,
      loggedInPattern: regex,
    );
  }
}

/// Output mapping section of a [ReaderRule].
class RuleOutput {
  const RuleOutput({
    this.noSubscriptionWhen,
    this.planName,
    this.accountName,
    this.nextDueDate,
    this.autoRenew,
    this.priceMinor,
    this.currency,
    this.noExpiry,
    this.quotaUnit,
    this.quotaUsed,
    this.quotaTotal,
    this.quotaCurrency,
  });

  final RuleCondition? noSubscriptionWhen;
  final RuleOutputField? planName;

  /// Optional email or user name of the signed-in account.
  final RuleOutputField? accountName;
  final RuleOutputField? nextDueDate;
  final RuleOutputField? autoRenew;
  final RuleOutputField? priceMinor;
  final RuleOutputField? currency;
  final RuleOutputField? noExpiry;
  final RuleOutputField? quotaUnit;
  final RuleOutputField? quotaUsed;
  final RuleOutputField? quotaTotal;
  final RuleOutputField? quotaCurrency;

  factory RuleOutput.fromJson(
    Object? raw, {
    required Set<String> seenStepIds,
    required Map<String, Set<String>> sensitiveByStep,
  }) {
    if (raw is! Map<String, Object?>) {
      throw RuleFormatException('output must be an object');
    }
    RuleOutputField? parseField(String key) {
      final value = raw[key];
      if (value == null) return null;
      return RuleOutputField.fromJson(
        value,
        fieldPath: 'output.$key',
        seenStepIds: seenStepIds,
        sensitiveByStep: sensitiveByStep,
      );
    }

    final noSubRaw = raw['noSubscriptionWhen'];
    final noSub = noSubRaw == null
        ? null
        : RuleCondition.fromJson(
            noSubRaw,
            fieldPath: 'output.noSubscriptionWhen',
            seenStepIds: seenStepIds,
            sensitiveByStep: sensitiveByStep,
          );

    return RuleOutput(
      noSubscriptionWhen: noSub,
      planName: parseField('planName'),
      accountName: parseField('accountName'),
      nextDueDate: parseField('nextDueDate'),
      autoRenew: parseField('autoRenew'),
      priceMinor: parseField('priceMinor'),
      currency: parseField('currency'),
      noExpiry: parseField('noExpiry'),
      quotaUnit: parseField('quotaUnit'),
      quotaUsed: parseField('quotaUsed'),
      quotaTotal: parseField('quotaTotal'),
      quotaCurrency: parseField('quotaCurrency'),
    );
  }
}

/// Declarative predicate used by `output.noSubscriptionWhen` (§6).
class RuleCondition {
  const RuleCondition._({
    this.from,
    this.inValues,
    this.hasEquals = false,
    this.equalsValue,
    this.matchesRegex,
    this.isNull,
    this.ignoreCase = false,
    this.anyOf,
    this.allOf,
  });

  final StepFieldRef? from;
  final List<Object?>? inValues;
  final bool hasEquals;
  final Object? equalsValue;
  final RegExp? matchesRegex;
  final bool? isNull;
  final bool ignoreCase;
  final List<RuleCondition>? anyOf;
  final List<RuleCondition>? allOf;

  factory RuleCondition.fromJson(
    Object? raw, {
    required String fieldPath,
    required Set<String> seenStepIds,
    required Map<String, Set<String>> sensitiveByStep,
  }) {
    if (raw is! Map<String, Object?>) {
      throw RuleFormatException('$fieldPath must be an object');
    }
    if (raw.containsKey('anyOf')) {
      final list = raw['anyOf'];
      if (list is! List || list.isEmpty) {
        throw RuleFormatException('$fieldPath.anyOf must be a non-empty list');
      }
      return RuleCondition._(
        anyOf: [
          for (var i = 0; i < list.length; i++)
            RuleCondition.fromJson(
              list[i],
              fieldPath: '$fieldPath.anyOf[$i]',
              seenStepIds: seenStepIds,
              sensitiveByStep: sensitiveByStep,
            ),
        ],
      );
    }
    if (raw.containsKey('allOf')) {
      final list = raw['allOf'];
      if (list is! List || list.isEmpty) {
        throw RuleFormatException('$fieldPath.allOf must be a non-empty list');
      }
      return RuleCondition._(
        allOf: [
          for (var i = 0; i < list.length; i++)
            RuleCondition.fromJson(
              list[i],
              fieldPath: '$fieldPath.allOf[$i]',
              seenStepIds: seenStepIds,
              sensitiveByStep: sensitiveByStep,
            ),
        ],
      );
    }

    final fromText = _requireNonEmptyString(raw['from'], '$fieldPath.from');
    final ref = _parseStepFieldRef(
      fromText,
      fieldPath: '$fieldPath.from',
      seenStepIds: seenStepIds,
      sensitiveByStep: sensitiveByStep,
    );

    final rawIn = raw['in'];
    List<Object?>? inValues;
    if (rawIn != null) {
      if (rawIn is! List) {
        throw RuleFormatException('$fieldPath.in must be a list');
      }
      inValues = List<Object?>.unmodifiable(rawIn);
    }

    final hasEquals = raw.containsKey('equals');
    final equalsValue = raw['equals'];

    RegExp? matchesRegex;
    if (raw['matches'] != null) {
      final pattern = raw['matches'];
      if (pattern is! String) {
        throw RuleFormatException('$fieldPath.matches must be a string');
      }
      try {
        matchesRegex = RegExp(pattern);
      } on FormatException {
        throw RuleFormatException('$fieldPath.matches is not a valid regex');
      }
    }

    final rawIsNull = raw['isNull'];
    if (rawIsNull != null && rawIsNull is! bool) {
      throw RuleFormatException('$fieldPath.isNull must be a bool');
    }

    final ignoreCase = raw['ignoreCase'] == true;
    if (inValues == null &&
        !hasEquals &&
        matchesRegex == null &&
        rawIsNull == null) {
      throw RuleFormatException(
        '$fieldPath must specify at least one of in, equals, matches, isNull',
      );
    }

    return RuleCondition._(
      from: ref,
      inValues: inValues,
      hasEquals: hasEquals,
      equalsValue: equalsValue,
      matchesRegex: matchesRegex,
      isNull: rawIsNull as bool?,
      ignoreCase: ignoreCase,
    );
  }

  /// Evaluates this condition against sanitized step results.
  bool evaluate(Map<String, Map<String, Object?>> stepResults) {
    final any = anyOf;
    if (any != null) {
      return any.any((c) => c.evaluate(stepResults));
    }
    final all = allOf;
    if (all != null) {
      return all.every((c) => c.evaluate(stepResults));
    }
    final ref = from!;
    final value = stepResults[ref.stepId]?[ref.field];

    // An empty selector on a public page is not proof of a free plan.
    if (value is String && value.trim().isEmpty) return false;
    if (isNull != null && (value == null) != isNull) return false;
    if (hasEquals && !_valuesMatch(value, equalsValue, ignoreCase)) {
      return false;
    }
    final list = inValues;
    if (list != null && !list.any((v) => _valuesMatch(value, v, ignoreCase))) {
      return false;
    }
    final regex = matchesRegex;
    if (regex != null) {
      if (value is! String || !regex.hasMatch(value)) return false;
    }
    return true;
  }

  static bool _valuesMatch(Object? a, Object? b, bool ignoreCase) {
    if (ignoreCase && a is String && b is String) {
      return a.trim().toLowerCase() == b.trim().toLowerCase();
    }
    if (a is String && b is String) {
      return a.trim() == b.trim();
    }
    return a == b;
  }
}

/// Output field mapping rule (`from`, `fallbackFrom`, `regex`, `map`,
/// `parse`, `const`, `default`).
class RuleOutputField {
  const RuleOutputField._({
    this.hasConst = false,
    this.constValue,
    this.from,
    this.fallbackFrom = const [],
    this.sumFrom = const [],
    this.regex,
    this.map,
    this.parse,
    this.defaultValue,
  });

  final bool hasConst;
  final Object? constValue;
  final StepFieldRef? from;
  final List<StepFieldRef> fallbackFrom;
  final List<StepFieldRef> sumFrom;
  final RegExp? regex;
  final Map<String, Object?>? map;
  final String? parse;
  final Object? defaultValue;

  static const _knownParsers = <String>{
    'string',
    'iso8601',
    'unixSeconds',
    'unixMillis',
    'date',
    'bool',
    'boolInvert',
    'int',
    'minorUnits',
    'currency',
  };

  factory RuleOutputField.fromJson(
    Object? raw, {
    required String fieldPath,
    required Set<String> seenStepIds,
    required Map<String, Set<String>> sensitiveByStep,
  }) {
    if (raw is! Map<String, Object?>) {
      throw RuleFormatException('$fieldPath must be an object');
    }
    final hasConst = raw.containsKey('const');
    final constValue = raw['const'];

    StepFieldRef? from;
    if (raw['from'] != null) {
      from = _parseStepFieldRef(
        _requireNonEmptyString(raw['from'], '$fieldPath.from'),
        fieldPath: '$fieldPath.from',
        seenStepIds: seenStepIds,
        sensitiveByStep: sensitiveByStep,
      );
    }

    final fallbackFrom = <StepFieldRef>[];
    final rawFallback = raw['fallbackFrom'];
    if (rawFallback != null) {
      if (rawFallback is! List) {
        throw RuleFormatException('$fieldPath.fallbackFrom must be a list');
      }
      for (var i = 0; i < rawFallback.length; i++) {
        fallbackFrom.add(
          _parseStepFieldRef(
            _requireNonEmptyString(
              rawFallback[i],
              '$fieldPath.fallbackFrom[$i]',
            ),
            fieldPath: '$fieldPath.fallbackFrom[$i]',
            seenStepIds: seenStepIds,
            sensitiveByStep: sensitiveByStep,
          ),
        );
      }
    }

    final sumFrom = <StepFieldRef>[];
    final rawSum = raw['sumFrom'];
    if (rawSum != null) {
      if (rawSum is! List || rawSum.isEmpty) {
        throw RuleFormatException(
          '$fieldPath.sumFrom must be a non-empty list',
        );
      }
      for (var i = 0; i < rawSum.length; i++) {
        sumFrom.add(
          _parseStepFieldRef(
            _requireNonEmptyString(rawSum[i], '$fieldPath.sumFrom[$i]'),
            fieldPath: '$fieldPath.sumFrom[$i]',
            seenStepIds: seenStepIds,
            sensitiveByStep: sensitiveByStep,
          ),
        );
      }
    }

    if (!hasConst && from == null && sumFrom.isEmpty) {
      throw RuleFormatException(
        '$fieldPath must declare const, from, or sumFrom',
      );
    }

    RegExp? regex;
    if (raw['regex'] != null) {
      final p = raw['regex'];
      if (p is! String) {
        throw RuleFormatException('$fieldPath.regex must be a string');
      }
      try {
        regex = RegExp(p);
      } on FormatException {
        throw RuleFormatException('$fieldPath.regex is not a valid regex');
      }
    }

    Map<String, Object?>? map;
    if (raw['map'] != null) {
      final m = raw['map'];
      if (m is! Map<String, Object?>) {
        throw RuleFormatException('$fieldPath.map must be an object');
      }
      map = Map<String, Object?>.unmodifiable(m);
    }

    String? parse;
    if (raw['parse'] != null) {
      final p = raw['parse'];
      if (p is! String || !_knownParsers.contains(p)) {
        throw RuleFormatException('$fieldPath.parse unsupported: $p');
      }
      parse = p;
    }

    return RuleOutputField._(
      hasConst: hasConst,
      constValue: constValue,
      from: from,
      fallbackFrom: List.unmodifiable(fallbackFrom),
      sumFrom: List.unmodifiable(sumFrom),
      regex: regex,
      map: map,
      parse: parse,
      defaultValue: raw['default'],
    );
  }

  Object? _resolveRaw(Map<String, Map<String, Object?>> stepResults) {
    if (hasConst) return constValue;
    if (sumFrom.isNotEmpty) {
      var total = 0;
      var any = false;
      for (final ref in sumFrom) {
        final candidate = stepResults[ref.stepId]?[ref.field];
        if (candidate == null) continue;
        final n = _asNum(candidate);
        if (n == null) continue;
        total += n.round();
        any = true;
      }
      return any ? total : defaultValue;
    }
    Object? raw = stepResults[from!.stepId]?[from!.field];
    if (_isBlank(raw)) {
      for (final fb in fallbackFrom) {
        final candidate = stepResults[fb.stepId]?[fb.field];
        if (!_isBlank(candidate)) {
          raw = candidate;
          break;
        }
      }
    }
    if (raw == null || raw is Map || raw is List) return defaultValue;

    if (regex != null && raw is String) {
      final match = regex!.firstMatch(raw);
      if (match == null) return defaultValue;
      raw = match.groupCount >= 1 ? match.group(1) : match.group(0);
      if (raw == null) return defaultValue;
    }

    final table = map;
    if (table != null) {
      final key = raw.toString().trim();
      if (table.containsKey(key)) {
        raw = table[key];
      } else {
        final lower = key.toLowerCase();
        for (final entry in table.entries) {
          if (entry.key.toLowerCase() == lower) {
            raw = entry.value;
            break;
          }
        }
      }
    }

    if (raw is Map || raw is List) return defaultValue;
    return raw ?? defaultValue;
  }

  static bool _isBlank(Object? v) =>
      v == null || (v is String && v.trim().isEmpty);

  String? evalString(Map<String, Map<String, Object?>> stepResults) {
    final value = _resolveRaw(stepResults);
    if (value == null || value is Map || value is List) return null;
    if (parse == 'currency') return parseCurrencyCode(value);
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  LocalDate? evalLocalDate(Map<String, Map<String, Object?>> stepResults) {
    final value = _resolveRaw(stepResults);
    if (value == null) return null;
    switch (parse) {
      case 'unixSeconds':
        final n = _asNum(value);
        if (n == null || n <= 0) return null;
        return LocalDate.fromDateTime(
          DateTime.fromMillisecondsSinceEpoch((n * 1000).round(), isUtc: true),
        );
      case 'unixMillis':
        final n = _asNum(value);
        if (n == null || n <= 0) return null;
        return LocalDate.fromDateTime(
          DateTime.fromMillisecondsSinceEpoch(n.round(), isUtc: true),
        );
      case 'iso8601':
        return _parseIso8601Date(value);
      case 'date':
      case null:
        return _parseFlexibleDate(value);
      default:
        return _parseFlexibleDate(value);
    }
  }

  bool? evalBool(Map<String, Map<String, Object?>> stepResults) {
    final value = _resolveRaw(stepResults);
    if (value == null) return null;
    final parsed = _parseBool(value);
    if (parsed == null) return null;
    return parse == 'boolInvert' ? !parsed : parsed;
  }

  int? evalInt(Map<String, Map<String, Object?>> stepResults) {
    final value = _resolveRaw(stepResults);
    if (value == null) return null;
    if (parse == 'minorUnits') return parseMinorUnits(value);
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  String? evalCurrency(Map<String, Map<String, Object?>> stepResults) {
    final value = _resolveRaw(stepResults);
    if (value == null) return null;
    return parseCurrencyCode(value);
  }

  QuotaUnit? evalQuotaUnit(Map<String, Map<String, Object?>> stepResults) {
    final value = _resolveRaw(stepResults);
    if (value == null) return null;
    return QuotaUnit.tryFromWire(value.toString());
  }
}

class StepFieldRef {
  const StepFieldRef(this.stepId, this.field);

  final String stepId;
  final String field;
}

final _templatePattern = RegExp(
  r'\{\{\s*([A-Za-z0-9_-]+)\.([A-Za-z0-9_-]+)\s*\}\}',
);

final _stepFieldPattern = RegExp(r'^([A-Za-z0-9_-]+)\.([A-Za-z0-9_-]+)$');

Map<String, Object?> _validateStep(
  Map<String, Object?> step, {
  required HostAllowlist allowlist,
  required Set<String> seenStepIds,
  required Map<String, Set<String>> sensitiveByStep,
}) {
  final stepId = _requireNonEmptyString(step['id'], 'step.id');
  if (seenStepIds.contains(stepId)) {
    throw RuleFormatException('duplicate step id: $stepId');
  }
  final type = _requireNonEmptyString(step['type'], 'step($stepId).type');

  final timeout = step['timeoutMs'];
  if (timeout != null && (timeout is! int || timeout <= 0)) {
    throw RuleFormatException('step($stepId).timeoutMs must be positive int');
  }

  final stepSensitive = <String>{};
  final rawSensitive = step['sensitive'];
  if (rawSensitive != null) {
    if (rawSensitive is! List) {
      throw RuleFormatException('step($stepId).sensitive must be a list');
    }
    for (final s in rawSensitive) {
      if (s is! String || s.isEmpty) {
        throw RuleFormatException(
          'step($stepId).sensitive entries must be non-empty strings',
        );
      }
      stepSensitive.add(s);
    }
  }

  switch (type) {
    case 'navigate':
      final url = _requireNonEmptyString(step['url'], 'step($stepId).url');
      _validateStepUrl(url, stepId, allowlist, seenStepIds);
      final waitFor = step['waitFor'];
      if (waitFor != null) {
        if (waitFor is! Map<String, Object?>) {
          throw RuleFormatException('step($stepId).waitFor must be an object');
        }
        final sel = waitFor['selector'];
        if (sel != null && (sel is! String || sel.isEmpty)) {
          throw RuleFormatException(
            'step($stepId).waitFor.selector must be non-empty string',
          );
        }
        final urlMatches = waitFor['urlMatches'];
        if (urlMatches != null) {
          if (urlMatches is! String || urlMatches.isEmpty) {
            throw RuleFormatException(
              'step($stepId).waitFor.urlMatches must be non-empty string',
            );
          }
          try {
            RegExp(urlMatches);
          } on FormatException {
            throw RuleFormatException(
              'step($stepId).waitFor.urlMatches invalid regex',
            );
          }
        }
      }
    case 'fetchJson':
      final url = _requireNonEmptyString(step['url'], 'step($stepId).url');
      _validateStepUrl(url, stepId, allowlist, seenStepIds);
      final method = step['method'];
      if (method != null) {
        if (method is! String ||
            (method.toUpperCase() != 'GET' && method.toUpperCase() != 'POST')) {
          throw RuleFormatException('step($stepId).method must be GET or POST');
        }
      }
      final headers = step['headers'];
      if (headers != null) {
        if (headers is! Map<String, Object?>) {
          throw RuleFormatException('step($stepId).headers must be an object');
        }
        for (final value in headers.values) {
          if (value is! String) {
            throw RuleFormatException(
              'step($stepId).headers values must be strings',
            );
          }
          _validateTemplateRefs(value, stepId, seenStepIds);
        }
      }
      final body = step['body'];
      if (body != null) {
        if (body is! String) {
          throw RuleFormatException('step($stepId).body must be a string');
        }
        _validateTemplateRefs(body, stepId, seenStepIds);
      }
      final paths = _validateExtractMap(step['extract'], stepId);
      for (final entry in paths.entries) {
        final lastKey = _lastJsonPathKey(entry.value);
        if (isSensitiveFieldName(entry.key) ||
            (lastKey != null && isSensitiveFieldName(lastKey))) {
          stepSensitive.add(entry.key);
        }
      }
    case 'domText':
      _requireNonEmptyString(step['selector'], 'step($stepId).selector');
      final regex = step['regex'];
      if (regex != null) {
        if (regex is! String) {
          throw RuleFormatException('step($stepId).regex must be a string');
        }
        try {
          RegExp(regex);
        } on FormatException {
          throw RuleFormatException('step($stepId).regex invalid regex');
        }
      }
      final alias = step['as'];
      if (alias != null && (alias is! String || alias.isEmpty)) {
        throw RuleFormatException('step($stepId).as must be non-empty string');
      }
      final resolvedAlias = (alias as String?) ?? 'text';
      if (isSensitiveFieldName(resolvedAlias)) {
        stepSensitive.add(resolvedAlias);
      }
    case 'extract':
      final from = _requireNonEmptyString(step['from'], 'step($stepId).from');
      if (!seenStepIds.contains(from)) {
        throw RuleFormatException(
          'step($stepId).from must reference an earlier step',
        );
      }
      final paths = _validateExtractMap(step['extract'], stepId);
      final sourceSensitive = sensitiveByStep[from] ?? const <String>{};
      for (final entry in paths.entries) {
        final firstKey = _firstJsonPathKey(entry.value);
        final lastKey = _lastJsonPathKey(entry.value);
        if ((firstKey != null && sourceSensitive.contains(firstKey)) ||
            isSensitiveFieldName(entry.key) ||
            (lastKey != null && isSensitiveFieldName(lastKey))) {
          stepSensitive.add(entry.key);
        }
      }
    default:
      throw RuleFormatException('unsupported step type: $type');
  }

  seenStepIds.add(stepId);
  if (stepSensitive.isNotEmpty) {
    sensitiveByStep[stepId] = stepSensitive;
  }
  return Map<String, Object?>.unmodifiable(step);
}

void _validateStepUrl(
  String rawUrl,
  String stepId,
  HostAllowlist allowlist,
  Set<String> seenStepIds,
) {
  _validateTemplateRefs(rawUrl, stepId, seenStepIds);
  // Replace templates with safe placeholder characters to validate the scheme
  // and static host immediately at load time.
  final hasTemplate = _templatePattern.hasMatch(rawUrl);
  final checkUrl = hasTemplate
      ? rawUrl.replaceAll(_templatePattern, 'placeholder')
      : rawUrl;
  final uri = Uri.tryParse(checkUrl);
  if (uri == null ||
      uri.scheme.toLowerCase() != 'https' ||
      !allowlist.allows(uri)) {
    throw RuleFormatException(
      'step($stepId).url must be an https URL inside allowedHosts',
    );
  }
  // Never allow templates inside the authority/host portion of the URL.
  if (hasTemplate) {
    final authorityEnd = rawUrl.indexOf('/', rawUrl.indexOf('://') + 3);
    final hostPart = authorityEnd == -1
        ? rawUrl
        : rawUrl.substring(0, authorityEnd);
    if (_templatePattern.hasMatch(hostPart)) {
      throw RuleFormatException(
        'step($stepId).url cannot interpolate templates inside the host',
      );
    }
  }
}

void _validateTemplateRefs(
  String input,
  String stepId,
  Set<String> seenStepIds,
) {
  for (final match in _templatePattern.allMatches(input)) {
    final refStep = match.group(1)!;
    if (!seenStepIds.contains(refStep)) {
      throw RuleFormatException(
        'step($stepId) references unknown or later step $refStep',
      );
    }
  }
}

Map<String, String> _validateExtractMap(Object? raw, String stepId) {
  if (raw == null) return const {};
  if (raw is! Map<String, Object?>) {
    throw RuleFormatException('step($stepId).extract must be an object');
  }
  final out = <String, String>{};
  for (final entry in raw.entries) {
    final path = entry.value;
    if (path is! String || !_isValidJsonPath(path)) {
      throw RuleFormatException(
        'step($stepId).extract[${entry.key}] has invalid JSONPath',
      );
    }
    out[entry.key] = path;
  }
  return out;
}

/// Normalized sensitive field names that must never be exported to `output`
/// or kept in sanitized step results (docs/architecture.md §0, §3.3).
const Set<String> sensitiveFieldNames = <String>{
  'token',
  'accesstoken',
  'refreshtoken',
  'idtoken',
  'sessiontoken',
  'csrf',
  'csrftoken',
  'cookie',
  'setcookie',
  'authorization',
  'password',
  'passwd',
  'secret',
  'clientsecret',
  'session',
  'sessionid',
  'apikey',
  'suburl',
  'subscribeurl',
  'subscriptionurl',
  'credential',
  'credentials',
  'jwt',
};

/// Returns true when [name] matches a known credential/session field name
/// after stripping `_` and `-` and lowercasing.
bool isSensitiveFieldName(String name) {
  final normalized = name
      .trim()
      .toLowerCase()
      .replaceAll('_', '')
      .replaceAll('-', '');
  return sensitiveFieldNames.contains(normalized);
}

final _dnsLabelPattern = RegExp(r'^[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?$');

String _validateAllowedHostEntry(String raw) {
  if (RegExp(r'\s').hasMatch(raw)) {
    throw RuleFormatException('allowedHosts entry cannot contain whitespace');
  }
  final host = raw.toLowerCase();
  if (host.contains('://') ||
      host.contains('/') ||
      host.contains('@') ||
      host.contains(':') ||
      host.contains('?') ||
      host.contains('#')) {
    throw RuleFormatException('allowedHosts must contain hostnames only');
  }
  if (host == '*') {
    throw RuleFormatException('allowedHosts cannot contain bare wildcard "*"');
  }
  final isWildcard = host.startsWith('*.');
  final domain = isWildcard ? host.substring(2) : host;
  if (domain.contains('*')) {
    throw RuleFormatException('allowedHosts wildcard only allowed as "*."');
  }
  final labels = domain.split('.');
  if (labels.length < 2) {
    throw RuleFormatException(
      'allowedHosts entry must have at least two domain labels',
    );
  }
  for (final label in labels) {
    if (!_dnsLabelPattern.hasMatch(label)) {
      throw RuleFormatException('allowedHosts contains invalid domain label');
    }
  }
  return host;
}

/// Validates the strict JSONPath subset allowed in rules: must select a
/// concrete field/element (no bare root `$`, no recursive descent `$..`,
/// and no `*` wildcards such as `$.*`, `[*]`, `['*']` or `["*"]`).
bool _isValidJsonPath(String path) {
  if (!path.startsWith(r'$') || path == r'$' || path.contains('..')) {
    return false;
  }
  var i = 1;
  while (i < path.length) {
    final ch = path[i];
    if (ch == '.') {
      i++;
      if (i >= path.length) return false;
      final start = i;
      while (i < path.length && path[i] != '.' && path[i] != '[') {
        i++;
      }
      if (i == start) return false;
      final segment = path.substring(start, i);
      if (segment == '*') return false;
    } else if (ch == '[') {
      final close = path.indexOf(']', i + 1);
      if (close == -1 || close == i + 1) return false;
      final inner = path.substring(i + 1, close);
      if (inner == '*') return false;
      final quoted =
          (inner.startsWith("'") && inner.endsWith("'") && inner.length >= 2) ||
          (inner.startsWith('"') && inner.endsWith('"') && inner.length >= 2);
      if (quoted) {
        final unquoted = inner.substring(1, inner.length - 1);
        if (unquoted.isEmpty || unquoted == '*') return false;
      } else if (int.tryParse(inner) == null) {
        return false;
      }
      i = close + 1;
    } else {
      return false;
    }
  }
  return true;
}

/// Returns the first object key segment of a JSONPath, if any.
String? _firstJsonPathKey(String path) {
  final keys = _jsonPathKeys(path);
  return keys.isEmpty ? null : keys.first;
}

/// Returns the final object key segment of a JSONPath, if any.
String? _lastJsonPathKey(String path) {
  final keys = _jsonPathKeys(path);
  return keys.isEmpty ? null : keys.last;
}

List<String> _jsonPathKeys(String path) {
  if (!path.startsWith(r'$') || path.length == 1) return const [];
  final keys = <String>[];
  var i = 1;
  while (i < path.length) {
    if (path[i] == '.') {
      i++;
      final start = i;
      while (i < path.length && path[i] != '.' && path[i] != '[') {
        i++;
      }
      if (i > start) keys.add(path.substring(start, i));
    } else if (path[i] == '[') {
      final close = path.indexOf(']', i + 1);
      if (close == -1) break;
      final inner = path.substring(i + 1, close);
      if (inner.length >= 2 &&
          ((inner.startsWith("'") && inner.endsWith("'")) ||
              (inner.startsWith('"') && inner.endsWith('"')))) {
        keys.add(inner.substring(1, inner.length - 1));
      }
      i = close + 1;
    } else {
      break;
    }
  }
  return keys;
}

StepFieldRef _parseStepFieldRef(
  String raw, {
  required String fieldPath,
  required Set<String> seenStepIds,
  required Map<String, Set<String>> sensitiveByStep,
}) {
  final match = _stepFieldPattern.firstMatch(raw.trim());
  if (match == null) {
    throw RuleFormatException('$fieldPath must be "stepId.field"');
  }
  final stepId = match.group(1)!;
  final field = match.group(2)!;
  if (!seenStepIds.contains(stepId)) {
    throw RuleFormatException('$fieldPath references unknown step $stepId');
  }
  if (sensitiveByStep[stepId]?.contains(field) == true ||
      isSensitiveFieldName(field)) {
    throw RuleFormatException(
      '$fieldPath cannot expose sensitive field $stepId.$field',
    );
  }
  return StepFieldRef(stepId, field);
}

String _requireNonEmptyString(Object? value, String name) {
  if (value is! String || value.trim().isEmpty) {
    throw RuleFormatException('$name must be a non-empty string');
  }
  return value.trim();
}

(int, int, int)? _parseSemver(String raw) {
  final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:[+-].*)?$').firstMatch(raw.trim());
  if (m == null) return null;
  return (int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
}

int _compareSemver(String a, String b) {
  final pa = _parseSemver(a);
  final pb = _parseSemver(b);
  if (pa == null || pb == null) return 0;
  if (pa.$1 != pb.$1) return pa.$1.compareTo(pb.$1);
  if (pa.$2 != pb.$2) return pa.$2.compareTo(pb.$2);
  return pa.$3.compareTo(pb.$3);
}

num? _asNum(Object value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value.trim());
  return null;
}

bool? _parseBool(Object value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'true':
      case '1':
      case 'yes':
      case 'on':
        return true;
      case 'false':
      case '0':
      case 'no':
      case 'off':
        return false;
    }
  }
  return null;
}

LocalDate? _parseIso8601Date(Object value) {
  if (value is num) {
    // Some APIs return Unix timestamps where ISO-8601 was expected; accept
    // seconds vs milliseconds conservatively only via explicit parsers.
    return null;
  }
  if (value is! String) return null;
  final s = value.trim();
  // Pure yyyy-MM-dd or ISO timestamp starting with yyyy-MM-dd.
  final ymd = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:$|[T\s])').firstMatch(s);
  if (ymd != null) {
    final year = int.parse(ymd[1]!);
    final month = int.parse(ymd[2]!);
    final day = int.parse(ymd[3]!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    if (s.length == 10) return LocalDate(year, month, day);
    final parsed = DateTime.tryParse(s);
    if (parsed == null) return null;
    return LocalDate(parsed.year, parsed.month, parsed.day);
  }
  return null;
}

const _monthNames = <String, int>{
  'jan': 1,
  'january': 1,
  'feb': 2,
  'february': 2,
  'mar': 3,
  'march': 3,
  'apr': 4,
  'april': 4,
  'may': 5,
  'jun': 6,
  'june': 6,
  'jul': 7,
  'july': 7,
  'aug': 8,
  'august': 8,
  'sep': 9,
  'sept': 9,
  'september': 9,
  'oct': 10,
  'october': 10,
  'nov': 11,
  'november': 11,
  'dec': 12,
  'december': 12,
};

LocalDate? _parseFlexibleDate(Object value) {
  if (value is! String) return null;
  final s = value.trim();
  final iso = _parseIso8601Date(s);
  if (iso != null) return iso;

  // yyyy/M/d, yyyy.M.d, yyyy-M-d, yyyy年M月d日
  final ymd = RegExp(r'(\d{4})\s*[-/.年]\s*(\d{1,2})\s*[-/.月]\s*(\d{1,2})\s*日?')
      .firstMatch(s);
  if (ymd != null) {
    final y = int.parse(ymd[1]!);
    final m = int.parse(ymd[2]!);
    final d = int.parse(ymd[3]!);
    if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
      return LocalDate(y, m, d);
    }
  }

  // "Jan 5, 2027" / "January 5 2027"
  final named = RegExp(r'\b([A-Za-z]+)\.?\s+(\d{1,2}),?\s+(\d{4})\b')
      .firstMatch(s);
  if (named != null) {
    final m = _monthNames[named[1]!.toLowerCase()];
    final d = int.parse(named[2]!);
    final y = int.parse(named[3]!);
    if (m != null && d >= 1 && d <= 31) {
      return LocalDate(y, m, d);
    }
  }
  return null;
}

/// Parses a major-unit price string or number (e.g. `"$19.99"`, `"¥39"`, `20`)
/// into minor currency units (`1999`, `3900`, `2000`) using exact decimal math.
int? parseMinorUnits(Object value) {
  if (value is int) return value >= 0 ? value * 100 : null;
  final text = value.toString().replaceAll(',', '').trim();
  final match = RegExp(r'(\d+)(?:\.(\d+))?').firstMatch(text);
  if (match == null) return null;
  final whole = int.tryParse(match[1]!);
  if (whole == null) return null;
  final fracRaw = match[2] ?? '';
  final fracPadded = '${fracRaw}00'.substring(0, 2);
  final frac = int.tryParse(fracPadded);
  if (frac == null) return null;
  return whole * 100 + frac;
}

/// Normalizes currency symbols or ISO 4217 codes to 3-letter uppercase codes.
String? parseCurrencyCode(Object value) {
  final s = value.toString().trim();
  if (s.isEmpty) return null;
  if (s.contains('¥') || s.contains('￥')) return 'CNY';
  if (s.contains('US\$') || s.contains('\$')) return 'USD';
  if (s.contains('€')) return 'EUR';
  if (s.contains('£')) return 'GBP';
  final upper = s.toUpperCase();
  if (upper == 'RMB') return 'CNY';
  if (RegExp(r'^[A-Z]{3}$').hasMatch(upper)) return upper;
  final codeMatch = RegExp(r'\b(USD|CNY|EUR|GBP|JPY|HKD|TWD)\b')
      .firstMatch(upper);
  return codeMatch?[1];
}
