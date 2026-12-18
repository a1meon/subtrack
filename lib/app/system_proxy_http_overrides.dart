import 'dart:async';
import 'dart:io'
    show
        HttpClient,
        HttpOverrides,
        InternetAddress,
        InternetAddressType,
        SecurityContext;

import 'package:flutter/foundation.dart';
import 'package:system_proxy/system_proxy.dart';

import '../shared/app_logger.dart';
import '../shared/log_redactor.dart';

/// Signature matching [HttpClient.findProxyFromEnvironment].
typedef EnvironmentProxyFinder = String Function(
  Uri url, {
  Map<String, String>? environment,
});

/// Global [HttpOverrides] backed by a cached Darwin CFNetwork system proxy
/// snapshot (`plugins/system_proxy`).
///
/// Because [HttpClient.findProxy] is synchronous, the OS proxy dictionary is
/// prefetched once during startup (before `SupabaseBootstrap`) and refreshed
/// asynchronously whenever the app returns to the foreground.
class SystemProxyHttpOverrides extends HttpOverrides {
  SystemProxyHttpOverrides({
    SystemProxySettings? initialSettings,
    Future<SystemProxySettings?> Function()? fetchSettings,
    EnvironmentProxyFinder? findProxyFromEnvironment,
  }) : _settings = initialSettings,
       _fetchSettings = fetchSettings ?? const SystemProxy().getProxySettings,
       _findProxyFromEnvironment =
           findProxyFromEnvironment ?? HttpClient.findProxyFromEnvironment;

  final Future<SystemProxySettings?> Function() _fetchSettings;
  final EnvironmentProxyFinder _findProxyFromEnvironment;

  SystemProxySettings? _settings;
  Future<void>? _refreshInFlight;

  /// Latest cached system proxy snapshot, or `null` when unavailable.
  SystemProxySettings? get currentSettings => _settings;

  static SystemProxyHttpOverrides? _installed;

  /// The currently installed global overrides instance, if [install] ran.
  static SystemProxyHttpOverrides? get installed => _installed;

  /// Fetches the initial OS proxy snapshot and installs [HttpOverrides.global].
  ///
  /// Must run after `WidgetsFlutterBinding.ensureInitialized()` and **before**
  /// `SupabaseBootstrap.initializeIfConfigured()` so Auth, Postgrest, Realtime
  /// WebSocket, and RuleStore HTTP clients all pick up the proxy. Never throws.
  static Future<SystemProxyHttpOverrides> install({
    Future<SystemProxySettings?> Function()? fetchSettings,
    EnvironmentProxyFinder? findProxyFromEnvironment,
  }) async {
    final overrides = SystemProxyHttpOverrides(
      fetchSettings: fetchSettings,
      findProxyFromEnvironment: findProxyFromEnvironment,
    );
    await overrides.refresh();
    HttpOverrides.global = overrides;
    _installed = overrides;
    return overrides;
  }

  /// Refreshes the cached snapshot on the installed overrides (no-op if none).
  /// Never throws.
  static Future<void> refreshInstalled() async {
    await _installed?.refresh();
  }

  /// Whether requests to [uri] are sent to a system proxy, which then resolves
  /// the host itself. Shared by the checks that look at locally resolved
  /// addresses, since those say nothing about a proxied connection.
  static bool isProxied(Uri uri) {
    final directive = _installed?.findProxy(uri);
    return directive != null && directive.toUpperCase().contains('PROXY ');
  }

  @visibleForTesting
  static void resetInstalledForTest({HttpOverrides? previousOverrides}) {
    _installed = null;
    HttpOverrides.global = previousOverrides;
  }

  /// Asynchronously refreshes the cached system proxy snapshot.
  ///
  /// Concurrent calls share the same in-flight fetch. Errors are caught and
  /// logged with redaction so startup and foreground resume never crash.
  Future<void> refresh() {
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    final run = _doRefresh();
    _refreshInFlight = run;
    return run;
  }

  Future<void> _doRefresh() async {
    try {
      _settings = await _fetchSettings();
    } on Object catch (e) {
      appLogger.w(
        'Failed to refresh system proxy settings: ${LogRedactor.redact('$e')}',
      );
    } finally {
      _refreshInFlight = null;
    }
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.findProxy = findProxy;
    return client;
  }

  /// Synchronous `HttpClient.findProxy` resolver evaluated against the latest
  /// cached [SystemProxySettings] snapshot.
  String findProxy(Uri uri) {
    final settings = _settings;
    if (settings == null) {
      return _findProxyFromEnvironment(uri);
    }

    final scheme = uri.scheme.toLowerCase();
    final rawEndpoint = switch (scheme) {
      'http' || 'ws' => settings.httpProxy,
      'https' || 'wss' => settings.httpsProxy,
      _ => null,
    };
    if (rawEndpoint == null) {
      return _findProxyFromEnvironment(uri);
    }

    // Defense-in-depth validation against malformed host/port injection.
    final endpoint = SystemProxyEndpoint.tryParse(
      host: rawEndpoint.host,
      port: rawEndpoint.port,
    );
    if (endpoint == null) {
      return _findProxyFromEnvironment(uri);
    }

    if (_shouldBypass(uri, settings)) {
      return 'DIRECT';
    }
    return 'PROXY ${endpoint.formattedHostPort}; DIRECT';
  }

  static bool _shouldBypass(Uri uri, SystemProxySettings settings) {
    final normalizedHost = _normalizeHost(uri.host);
    if (normalizedHost.isEmpty) return true;
    if (_isLoopbackHost(normalizedHost)) return true;

    if (settings.excludeSimpleHostnames && _isSimpleHostname(normalizedHost)) {
      return true;
    }

    for (final rawPattern in settings.exceptions) {
      if (_matchesException(normalizedHost, uri.port, rawPattern)) {
        return true;
      }
    }
    return false;
  }

  /// Apple CFNetwork simple-hostname check: non-empty host without dots and
  /// without IPv6 literal delimiters (`:`, `[`, `]`).
  static bool _isSimpleHostname(String host) =>
      host.isNotEmpty &&
      !host.contains('.') &&
      !host.contains(':') &&
      !host.contains('[') &&
      !host.contains(']');

  static String _normalizeHost(String host) {
    var result = host.trim().toLowerCase();
    if (result.startsWith('[') && result.endsWith(']') && result.length > 2) {
      result = result.substring(1, result.length - 1);
    }
    if (result.endsWith('.') && result.length > 1) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  static bool _isLoopbackHost(String host) {
    if (host == 'localhost' || host.endsWith('.localhost')) return true;
    final ip = InternetAddress.tryParse(host);
    if (ip == null) return false;
    if (ip.type == InternetAddressType.IPv4) {
      return ip.rawAddress[0] == 127;
    }
    return ip.isLoopback;
  }

  static bool _matchesException(String host, int port, String rawPattern) {
    var pattern = rawPattern.trim().toLowerCase();
    if (pattern.isEmpty) return false;
    if (pattern == '*') return true;
    if (pattern == '<local>') return _isSimpleHostname(host);

    // Extract optional :port suffix (handling bracketed [ipv6]:port as well).
    int? expectedPort;
    if (pattern.startsWith('[')) {
      final closeIdx = pattern.indexOf(']');
      if (closeIdx > 1) {
        final rest = pattern.substring(closeIdx + 1);
        if (rest.startsWith(':')) {
          expectedPort = int.tryParse(rest.substring(1));
          if (expectedPort == null) return false;
        } else if (rest.isNotEmpty) {
          return false;
        }
        pattern = pattern.substring(1, closeIdx);
      }
    } else if (!pattern.contains('/')) {
      final firstColon = pattern.indexOf(':');
      final lastColon = pattern.lastIndexOf(':');
      if (firstColon != -1 && firstColon == lastColon) {
        final parsedPort = int.tryParse(pattern.substring(firstColon + 1));
        if (parsedPort != null) {
          expectedPort = parsedPort;
          pattern = pattern.substring(0, firstColon);
        }
      }
    }

    if (expectedPort != null && expectedPort != port) {
      return false;
    }

    if (pattern.endsWith('.') && pattern.length > 1) {
      pattern = pattern.substring(0, pattern.length - 1);
    }
    if (pattern.isEmpty) return false;

    // CIDR notation (including macOS shorthand such as `169.254/16` or `10/8`).
    if (pattern.contains('/')) {
      return _matchesCidr(host, pattern);
    }

    // Wildcard subdomain `*.example.com` matches subdomains on dot boundaries.
    if (pattern.startsWith('*.') && !pattern.substring(2).contains('*')) {
      final suffix = pattern.substring(1); // `.example.com`
      return host.endsWith(suffix);
    }

    // Leading-dot suffix `.example.com` matches both apex and subdomains.
    if (pattern.startsWith('.') && !pattern.contains('*')) {
      final bare = pattern.substring(1);
      return host == bare || host.endsWith(pattern);
    }

    // General wildcard glob (e.g. `192.168.*` or `api-*.corp.test`).
    if (pattern.contains('*')) {
      final escaped = pattern.split('*').map(RegExp.escape).join('.*');
      return RegExp('^$escaped\$').hasMatch(host);
    }

    return host == pattern;
  }

  static bool _matchesCidr(String host, String cidr) {
    final parts = cidr.split('/');
    if (parts.length != 2) return false;
    final prefixLen = int.tryParse(parts[1]);
    if (prefixLen == null || prefixLen < 0) return false;

    final hostIp = InternetAddress.tryParse(host);
    if (hostIp == null) return false;

    final netStr = parts[0];
    if (netStr.contains(':')) {
      if (hostIp.type != InternetAddressType.IPv6 || prefixLen > 128) {
        return false;
      }
      final netIp = InternetAddress.tryParse(netStr);
      if (netIp == null || netIp.type != InternetAddressType.IPv6) {
        return false;
      }
      return _bytesMatchPrefix(hostIp.rawAddress, netIp.rawAddress, prefixLen);
    }

    if (hostIp.type != InternetAddressType.IPv4 || prefixLen > 32) {
      return false;
    }
    final netBytes = _parseIpv4PrefixBytes(netStr);
    if (netBytes == null) return false;
    return _bytesMatchPrefix(hostIp.rawAddress, netBytes, prefixLen);
  }

  /// Parses full (`192.168.1.0`) or macOS shorthand (`169.254`, `10`) IPv4
  /// network prefixes into 4 bytes right-padded with zeros.
  static List<int>? _parseIpv4PrefixBytes(String text) {
    final octets = text.split('.');
    if (octets.isEmpty || octets.length > 4) return null;
    final bytes = <int>[0, 0, 0, 0];
    for (var i = 0; i < octets.length; i++) {
      final value = int.tryParse(octets[i]);
      if (value == null || value < 0 || value > 255) return null;
      bytes[i] = value;
    }
    return bytes;
  }

  static bool _bytesMatchPrefix(
    List<int> hostBytes,
    List<int> netBytes,
    int prefixLen,
  ) {
    final fullBytes = prefixLen ~/ 8;
    for (var i = 0; i < fullBytes; i++) {
      if (hostBytes[i] != netBytes[i]) return false;
    }
    final remainingBits = prefixLen % 8;
    if (remainingBits == 0) return true;
    final mask = (0xFF << (8 - remainingBits)) & 0xFF;
    return (hostBytes[fullBytes] & mask) == (netBytes[fullBytes] & mask);
  }
}
