import 'dart:async';
import 'dart:convert';
import 'dart:io' hide Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/local/platform_catalog_entry.dart';
import '../data/repositories/device_settings_store.dart';
import '../domain/services/clock.dart';
import '../shared/app_logger.dart';
import '../shared/log_redactor.dart';
import 'rule_engine/reader_rule.dart';
import 'rule_verifier.dart';

/// HTTP response from fetching a remote rule package or `index.json`.
class RuleHttpResponse {
  const RuleHttpResponse({required this.statusCode, this.body, this.etag});

  final int statusCode;
  final String? body;
  final String? etag;
}

/// Fetches rule files from the public `reader-rules/` bucket with ETag
/// conditional requests (`If-None-Match`).
abstract interface class RemoteRuleFetcher {
  Future<RuleHttpResponse> fetch(String relativePath, {String? etag});
}

/// Default [RemoteRuleFetcher] talking to `${baseUrl}/<relativePath>` via
/// `dart:io` [HttpClient].
class HttpRemoteRuleFetcher implements RemoteRuleFetcher {
  HttpRemoteRuleFetcher({
    required Uri baseUri,
    this.timeout = const Duration(seconds: 10),
  }) : _baseUri = baseUri.path.endsWith('/')
           ? baseUri
           : baseUri.replace(path: '${baseUri.path}/');

  /// Convenience constructor for Supabase Storage public bucket `reader-rules`.
  factory HttpRemoteRuleFetcher.supabaseBucket(String supabaseUrl) {
    final trimmed = supabaseUrl.endsWith('/')
        ? supabaseUrl.substring(0, supabaseUrl.length - 1)
        : supabaseUrl;
    return HttpRemoteRuleFetcher(
      baseUri: Uri.parse('$trimmed/storage/v1/object/public/reader-rules/'),
    );
  }

  final Uri _baseUri;
  final Duration timeout;

  @override
  Future<RuleHttpResponse> fetch(String relativePath, {String? etag}) async {
    final clean = relativePath.startsWith('/')
        ? relativePath.substring(1)
        : relativePath;
    final uri = _baseUri.resolve(clean);
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.getUrl(uri).timeout(timeout);
      if (etag != null && etag.isNotEmpty) {
        request.headers.set(HttpHeaders.ifNoneMatchHeader, etag);
      }
      final response = await request.close().timeout(timeout);
      final body = response.statusCode == HttpStatus.notModified
          ? null
          : await utf8.decodeStream(response).timeout(timeout);
      return RuleHttpResponse(
        statusCode: response.statusCode,
        body: body,
        etag: response.headers.value(HttpHeaders.etagHeader),
      );
    } finally {
      client.close(force: true);
    }
  }
}

/// Loads bundled fallback rule JSON strings shipped inside the app package.
abstract interface class RuleBundleLoader {
  Future<String?> loadRuleJson(String platformId);
}

/// Loads bundled rules from Flutter assets (`rules/<platformId>.json`).
class AssetRuleBundleLoader implements RuleBundleLoader {
  const AssetRuleBundleLoader(this._bundle, {this.prefix = 'rules'});

  final AssetBundle _bundle;
  final String prefix;

  @override
  Future<String?> loadRuleJson(String platformId) async {
    try {
      return await _bundle.loadString('$prefix/$platformId.json');
    } on Object {
      return null;
    }
  }
}

/// Local persistence for verified remote rules, catalog `index.json`, ETags
/// and last-checked timestamp (local only, never synced).
abstract interface class RuleCacheStore {
  Future<Map<String, Object?>?> read(String key);
  Future<void> write(String key, Map<String, Object?>? value);
}

/// [RuleCacheStore] backed by local [DeviceSettingsStore].
class DeviceSettingsRuleCache implements RuleCacheStore {
  const DeviceSettingsRuleCache(this._settings);

  final DeviceSettingsStore _settings;

  @override
  Future<Map<String, Object?>?> read(String key) =>
      _settings.watchJson(key).first;

  @override
  Future<void> write(String key, Map<String, Object?>? value) =>
      _settings.putJson(key, value);
}

/// In-memory [RuleCacheStore] for standalone tests.
class InMemoryRuleCache implements RuleCacheStore {
  final Map<String, Map<String, Object?>> _entries = {};

  @override
  Future<Map<String, Object?>?> read(String key) async => _entries[key];

  @override
  Future<void> write(String key, Map<String, Object?>? value) async {
    if (value == null) {
      _entries.remove(key);
    } else {
      _entries[key] = value;
    }
  }
}

/// Read-only snapshot of active reader rule versions and the most recent
/// successful OTA update check timestamp.
@immutable
class RuleStoreStatus {
  RuleStoreStatus({Map<String, int> versions = const {}, this.lastCheckedAt})
    : versions = Map.unmodifiable(
        Map<String, int>.fromEntries(
          versions.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
        ),
      );

  /// Active rule version per `platformId`, sorted deterministically by key.
  final Map<String, int> versions;

  /// UTC timestamp of the most recent successful remote rule check, or `null`
  /// if no remote check has completed yet.
  final DateTime? lastCheckedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RuleStoreStatus &&
          lastCheckedAt == other.lastCheckedAt &&
          mapEquals(versions, other.versions);

  @override
  int get hashCode => Object.hash(
    lastCheckedAt,
    Object.hashAll(versions.entries.map((e) => Object.hash(e.key, e.value))),
  );

  @override
  String toString() =>
      'RuleStoreStatus(versions: $versions, lastCheckedAt: $lastCheckedAt)';
}

/// Summary returned by [RuleStore.checkForUpdates].
class RuleRefreshReport {
  const RuleRefreshReport({
    this.updatedPlatforms = const [],
    this.rejectedPlatforms = const [],
    this.notModified = false,
    this.indexRejected = false,
    this.skippedReason,
  });

  final List<String> updatedPlatforms;
  final List<String> rejectedPlatforms;
  final bool notModified;
  final bool indexRejected;
  final String? skippedReason;
}

/// Manages reader rules and the signed platform catalog
/// (docs/architecture.md §3.3):
///
/// - Downloads `index.json` and platform rules from `reader-rules/` at most
///   once every [checkInterval] (default 24h) using ETags.
/// - Verifies every remote (and cached remote) payload with [RuleVerifier]
///   (Ed25519). Unverified or tampered rules are NEVER loaded, logged with
///   redaction, and fall back to the bundled rule shipped with the app.
class RuleStore {
  RuleStore({
    required this.verifier,
    required this.bundleLoader,
    required this.clock,
    RuleCacheStore? cache,
    this.remoteFetcher,
    this.appVersion = '1.0.0',
    this.checkInterval = const Duration(hours: 24),
    this.verifyBundled = false,
    Iterable<String> knownPlatformIds = defaultBundledPlatformIds,
  }) : _cache = cache ?? InMemoryRuleCache(),
       _knownPlatformIds = List.unmodifiable(knownPlatformIds);

  static const List<String> defaultBundledPlatformIds = [
    'chatgpt',
    'claude',
    'runninghub',
    'cursor',
    'midjourney',
    'perplexity',
    'netflix',
    'bilibili',
    'spotify',
  ];

  static const _metaKey = 'reader_rules_meta';
  static const _indexKey = 'reader_rules_index';
  static String _ruleKey(String platformId) => 'reader_rule_$platformId';

  final RuleVerifier verifier;
  final RuleBundleLoader bundleLoader;
  final Clock clock;
  final RuleCacheStore _cache;
  final RemoteRuleFetcher? remoteFetcher;
  final String appVersion;
  final Duration checkInterval;
  final List<String> _knownPlatformIds;

  /// When true, even bundled fallback rules must pass Ed25519 verification.
  final bool verifyBundled;

  final Map<String, ReaderRule> _memory = {};
  final StreamController<RuleStoreStatus> _statusController =
      StreamController<RuleStoreStatus>.broadcast();
  DateTime? _lastCheckedAt;
  Future<RuleRefreshReport>? _inFlightCheck;
  bool _disposed = false;

  /// Synchronous read-only snapshot of currently loaded rule versions and the
  /// last known remote check timestamp.
  ///
  /// Call [loadStatus] or watch [watchStatus] to ensure bundled/cached rules
  /// and persisted check metadata are hydrated first.
  RuleStoreStatus get status => RuleStoreStatus(
    versions: {
      for (final entry in _memory.entries) entry.key: entry.value.version,
    },
    lastCheckedAt: _lastCheckedAt,
  );

  /// Hydrates active rule versions for all known platforms (bundled + verified
  /// cached catalog) and persisted `lastCheckedAt`, then returns the resulting
  /// immutable [RuleStoreStatus].
  Future<RuleStoreStatus> loadStatus() async {
    await _hydrateLastCheckedAt();
    final platformIds = <String>{..._knownPlatformIds, ..._memory.keys};
    final catalog = await loadVerifiedCatalog();
    if (catalog != null) {
      for (final entry in catalog) {
        if (entry.supportsInAppRead) {
          platformIds.add(entry.platformId);
        }
      }
    }
    for (final id in platformIds) {
      await getRule(id);
    }
    return status;
  }

  /// Emits the hydrated [RuleStoreStatus] immediately, followed by updates
  /// whenever active rule versions or [RuleStoreStatus.lastCheckedAt] change.
  Stream<RuleStoreStatus> watchStatus() async* {
    yield await loadStatus();
    if (!_disposed) {
      yield* _statusController.stream;
    }
  }

  /// Releases the internal status broadcast stream.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_statusController.close());
  }

  /// Verifies [rawJson] with Ed25519 and parses/validates it as a [ReaderRule].
  ///
  /// Returns `null` (and logs a redacted warning) if signature verification,
  /// schema validation, [expectedPlatformId], or [appVersion] checks fail.
  ReaderRule? loadVerifiedRule(String rawJson, {String? expectedPlatformId}) {
    final label = expectedPlatformId ?? 'rule';
    final verification = verifier.verifyJsonString(rawJson, label: label);
    if (!verification.isValid) {
      return null;
    }
    return _parseCompatibleRule(
      rawJson,
      label: label,
      expectedPlatformId: expectedPlatformId,
    );
  }

  /// Resolves the best valid rule for [platformId], preferring a verified
  /// cached remote rule over the bundled fallback whenever its version is
  /// newer (or equal), and falling back to the bundled copy on any
  /// verification or schema error.
  Future<ReaderRule?> getRule(String platformId) async {
    final cached = _memory[platformId];
    if (cached != null) return cached;

    ReaderRule? remoteRule;
    final stored = await _cache.read(_ruleKey(platformId));
    final storedRaw = stored?['raw'];
    if (storedRaw is String) {
      remoteRule = loadVerifiedRule(storedRaw, expectedPlatformId: platformId);
      if (remoteRule == null) {
        // Tampered or rotated-key cache entry: evict and fall back.
        await _cache.write(_ruleKey(platformId), null);
      }
    }

    ReaderRule? bundledRule;
    final bundledRaw = await bundleLoader.loadRuleJson(platformId);
    if (bundledRaw != null) {
      bundledRule = verifyBundled
          ? loadVerifiedRule(bundledRaw, expectedPlatformId: platformId)
          : _parseCompatibleRule(
              bundledRaw,
              label: 'bundled:$platformId',
              expectedPlatformId: platformId,
            );
    }

    final chosen = _pickNewer(remoteRule, bundledRule);
    if (chosen != null) {
      final previous = _memory[platformId];
      _memory[platformId] = chosen;
      if (previous?.version != chosen.version) {
        _emitStatus();
      }
    }
    return chosen;
  }

  /// Returns the verified platform catalog from cached `index.json`, or `null`
  /// so callers fall back to `assets/platforms.json` (§3.3).
  Future<List<PlatformCatalogEntry>?> loadVerifiedCatalog() async {
    final stored = await _cache.read(_indexKey);
    final raw = stored?['raw'];
    if (raw is! String) return null;
    final verification = verifier.verifyJsonString(raw, label: 'index.json');
    if (!verification.isValid) {
      await _cache.write(_indexKey, null);
      return null;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, Object?>;
      final list = decoded['platforms'] as List<Object?>?;
      if (list == null) return null;
      return [
        for (final item in list)
          PlatformCatalogEntry.fromJson(item as Map<String, Object?>),
      ];
    } on Object catch (e) {
      appLogger.w(
        'Cached rule index could not be parsed: ${LogRedactor.redact('$e')}',
      );
      return null;
    }
  }

  /// Checks `reader-rules/index.json` and updates any platform rule whose
  /// verified remote version is newer than the currently active rule.
  ///
  /// Concurrent calls coalesce onto the active in-flight check to prevent
  /// duplicate network fetches and cache races.
  Future<RuleRefreshReport> checkForUpdates({bool force = false}) {
    final existing = _inFlightCheck;
    if (existing != null) return existing;
    final run = _runCheckForUpdates(force: force);
    _inFlightCheck = run;
    return run.whenComplete(() {
      if (identical(_inFlightCheck, run)) {
        _inFlightCheck = null;
      }
    });
  }

  Future<RuleRefreshReport> _runCheckForUpdates({required bool force}) async {
    final fetcher = remoteFetcher;
    if (fetcher == null) {
      return const RuleRefreshReport(skippedReason: 'no_remote_fetcher');
    }
    if (!verifier.hasValidPublicKey) {
      appLogger.i('Skipping remote rule check: RULE_PUBLIC_KEY not configured');
      return const RuleRefreshReport(skippedReason: 'missing_public_key');
    }

    final now = clock.now().toUtc();
    final meta = await _cache.read(_metaKey);
    final lastCheckedRaw = meta?['lastCheckedAt'];
    if (lastCheckedRaw is String) {
      final lastChecked = DateTime.tryParse(lastCheckedRaw)?.toUtc();
      if (lastChecked != null) {
        _setLastCheckedAt(lastChecked);
        if (!force && now.difference(lastChecked) < checkInterval) {
          return const RuleRefreshReport(
            skippedReason: 'within_check_interval',
          );
        }
      }
    }

    final storedIndex = await _cache.read(_indexKey);
    final indexEtag = storedIndex?['etag'] as String?;

    final RuleHttpResponse indexResp;
    try {
      indexResp = await fetcher.fetch('index.json', etag: indexEtag);
    } on Object catch (e) {
      appLogger.w(
        'Failed to fetch reader-rules/index.json: ${LogRedactor.redact('$e')}',
      );
      return const RuleRefreshReport(skippedReason: 'network_error');
    }

    if (indexResp.statusCode == HttpStatus.notModified) {
      final cachedRaw = storedIndex?['raw'];
      final cachedEntries = cachedRaw is String
          ? _parseVerifiedIndexEntries(cachedRaw)
          : null;
      if (cachedEntries == null) {
        await _saveLastChecked(now);
        return const RuleRefreshReport(notModified: true);
      }
      final pending = await _syncBehindPlatforms(
        entries: cachedEntries,
        fetcher: fetcher,
      );
      if (pending.updated.isEmpty && pending.rejected.isEmpty) {
        await _saveLastChecked(now);
        return const RuleRefreshReport(notModified: true);
      }
      if (pending.rejected.isEmpty) {
        await _saveLastChecked(now);
      }
      return RuleRefreshReport(
        updatedPlatforms: List.unmodifiable(pending.updated),
        rejectedPlatforms: List.unmodifiable(pending.rejected),
        notModified: pending.updated.isEmpty && pending.rejected.isEmpty,
      );
    }
    if (indexResp.statusCode != HttpStatus.ok || indexResp.body == null) {
      appLogger.w(
        'Unexpected status fetching reader-rules/index.json: '
        'HTTP ${indexResp.statusCode}',
      );
      return const RuleRefreshReport(skippedReason: 'http_error');
    }

    final indexBody = indexResp.body!;
    final entries = _parseVerifiedIndexEntries(indexBody);
    if (entries == null) {
      return const RuleRefreshReport(indexRejected: true);
    }

    final syncOutcome = await _syncBehindPlatforms(
      entries: entries,
      fetcher: fetcher,
    );

    // Only persist the index ETag and advance lastCheckedAt when every
    // advertised platform succeeded; otherwise keep retrying without getting
    // stuck behind HTTP 304 / 24h throttle.
    await _cache.write(_indexKey, <String, Object?>{
      'raw': indexBody,
      if (syncOutcome.rejected.isEmpty && indexResp.etag != null)
        'etag': indexResp.etag,
    });
    if (syncOutcome.rejected.isEmpty) {
      await _saveLastChecked(now);
    }

    return RuleRefreshReport(
      updatedPlatforms: List.unmodifiable(syncOutcome.updated),
      rejectedPlatforms: List.unmodifiable(syncOutcome.rejected),
    );
  }

  List<PlatformCatalogEntry>? _parseVerifiedIndexEntries(String indexBody) {
    final indexCheck = verifier.verifyJsonString(
      indexBody,
      label: 'index.json',
    );
    if (!indexCheck.isValid) return null;
    try {
      final decoded = jsonDecode(indexBody) as Map<String, Object?>;
      final list = decoded['platforms'] as List<Object?>? ?? const [];
      return [
        for (final item in list)
          PlatformCatalogEntry.fromJson(item as Map<String, Object?>),
      ];
    } on Object catch (e) {
      appLogger.w(
        'Verified index.json has invalid schema: ${LogRedactor.redact('$e')}',
      );
      return null;
    }
  }

  Future<({List<String> updated, List<String> rejected})> _syncBehindPlatforms({
    required List<PlatformCatalogEntry> entries,
    required RemoteRuleFetcher fetcher,
  }) async {
    final updated = <String>[];
    final rejected = <String>[];

    for (final entry in entries) {
      if (!entry.supportsInAppRead) continue;
      final remoteVersion = entry.ruleVersion;
      if (remoteVersion == null) continue;
      final platformId = entry.platformId;
      final current = await getRule(platformId);
      if (current != null && current.version >= remoteVersion) {
        continue;
      }

      final cachedMeta = await _cache.read(_ruleKey(platformId));
      final ruleEtag = cachedMeta?['etag'] as String?;
      final RuleHttpResponse ruleResp;
      try {
        ruleResp = await fetcher.fetch('$platformId.json', etag: ruleEtag);
      } on Object catch (e) {
        appLogger.w(
          'Failed to fetch rule [$platformId]: ${LogRedactor.redact('$e')}',
        );
        rejected.add(platformId);
        continue;
      }

      if (ruleResp.statusCode == HttpStatus.notModified) {
        // Only treat 304 as satisfied if local rule actually meets target version.
        if (current == null || current.version < remoteVersion) {
          appLogger.w(
            'Rule [$platformId] returned HTTP 304 while local version '
            '(${current?.version ?? 0}) is still below target $remoteVersion',
          );
          rejected.add(platformId);
        }
        continue;
      }
      if (ruleResp.statusCode != HttpStatus.ok || ruleResp.body == null) {
        appLogger.w(
          'Unexpected status fetching rule [$platformId]: '
          'HTTP ${ruleResp.statusCode}',
        );
        rejected.add(platformId);
        continue;
      }

      final parsed = loadVerifiedRule(
        ruleResp.body!,
        expectedPlatformId: platformId,
      );
      if (parsed == null) {
        rejected.add(platformId);
        continue;
      }

      // Prevent OTA rollback/downgrade attacks: the verified rule version must
      // satisfy both the signed index target and the currently active version.
      final minAllowedVersion = current == null
          ? remoteVersion
          : (current.version > remoteVersion ? current.version : remoteVersion);
      if (parsed.version < minAllowedVersion) {
        appLogger.w(
          'Rule [$platformId] downgrade rejected: got v${parsed.version}, '
          'expected >= v$minAllowedVersion',
        );
        rejected.add(platformId);
        continue;
      }

      await _cache.write(_ruleKey(platformId), <String, Object?>{
        'raw': ruleResp.body!,
        if (ruleResp.etag != null) 'etag': ruleResp.etag,
      });
      _memory[platformId] = parsed;
      _emitStatus();
      updated.add(platformId);
    }

    return (updated: updated, rejected: rejected);
  }

  /// Drops the in-memory rule cache (useful in tests or after key rotation).
  void clearMemoryCache() {
    if (_memory.isEmpty) return;
    _memory.clear();
    _emitStatus();
  }

  Future<void> _hydrateLastCheckedAt() async {
    if (_lastCheckedAt != null) return;
    final meta = await _cache.read(_metaKey);
    final raw = meta?['lastCheckedAt'];
    if (raw is String) {
      final parsed = DateTime.tryParse(raw)?.toUtc();
      if (parsed != null) {
        _setLastCheckedAt(parsed);
      }
    }
  }

  void _setLastCheckedAt(DateTime timestamp) {
    final utc = timestamp.toUtc();
    if (_lastCheckedAt == utc) return;
    _lastCheckedAt = utc;
    _emitStatus();
  }

  void _emitStatus() {
    if (_disposed || _statusController.isClosed) return;
    _statusController.add(status);
  }

  Future<void> _saveLastChecked(DateTime now) async {
    final utc = now.toUtc();
    await _cache.write(_metaKey, {'lastCheckedAt': utc.toIso8601String()});
    _setLastCheckedAt(utc);
  }

  ReaderRule? _parseCompatibleRule(
    String rawJson, {
    required String label,
    String? expectedPlatformId,
  }) {
    final ReaderRule rule;
    try {
      rule = ReaderRule.parseJsonString(rawJson);
    } on RuleFormatException catch (e) {
      appLogger.w('Rule [$label] rejected by schema validator: ${e.message}');
      return null;
    }
    if (expectedPlatformId != null && rule.platformId != expectedPlatformId) {
      appLogger.w(
        'Rule [$label] platformId mismatch: expected $expectedPlatformId, '
        'got ${rule.platformId}',
      );
      return null;
    }
    if (!rule.isCompatibleWithApp(appVersion)) {
      appLogger.i(
        'Rule [$label] requires app >= ${rule.minAppVersion} '
        '(current $appVersion); skipping',
      );
      return null;
    }
    return rule;
  }

  static ReaderRule? _pickNewer(ReaderRule? remote, ReaderRule? bundled) {
    if (remote == null) return bundled;
    if (bundled == null) return remote;
    return remote.version >= bundled.version ? remote : bundled;
  }
}
