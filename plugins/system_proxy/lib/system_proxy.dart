/// Darwin system proxy settings via CFNetwork (iOS 17+ / macOS 14+).
library;

import 'dart:io' show InternetAddress, InternetAddressType;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A validated proxy host and TCP port (`1..65535`).
@immutable
class SystemProxyEndpoint {
  const SystemProxyEndpoint({required this.host, required this.port});

  /// Returns a validated [SystemProxyEndpoint], or `null` if [host] or [port]
  /// is missing, out of range, or contains characters that could inject
  /// additional `HttpClient.findProxy` directives.
  static SystemProxyEndpoint? tryParse({
    required Object? host,
    required Object? port,
  }) {
    if (host is! String) return null;
    final sanitizedHost = sanitizeProxyHost(host);
    if (sanitizedHost == null) return null;

    final int? parsedPort = switch (port) {
      final int value => value,
      final num value when value == value.toInt() => value.toInt(),
      final String value => int.tryParse(value.trim()),
      _ => null,
    };
    if (parsedPort == null || parsedPort < 1 || parsedPort > 65535) {
      return null;
    }
    return SystemProxyEndpoint(host: sanitizedHost, port: parsedPort);
  }

  /// Sanitized proxy host (IPv4, unbracketed IPv6, or valid DNS hostname).
  final String host;

  /// Valid TCP port in `1..65535`.
  final int port;

  /// Formats `host:port` (or `[ipv6]:port`) for `dart:io` `PROXY` directives.
  String get formattedHostPort =>
      host.contains(':') ? '[$host]:$port' : '$host:$port';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemProxyEndpoint && host == other.host && port == other.port;

  @override
  int get hashCode => Object.hash(host, port);

  @override
  String toString() => 'SystemProxyEndpoint($formattedHostPort)';
}

/// Validates and normalizes a proxy host string, rejecting directive-injection
/// characters such as spaces, semicolons, slashes, or control characters.
String? sanitizeProxyHost(String raw) {
  for (final code in raw.codeUnits) {
    if (code < 0x20 || code >= 0x7F) return null;
  }
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.length > 255) return null;

  if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
    final bare = trimmed.substring(1, trimmed.length - 1);
    if (bare.isEmpty) return null;
    final ip = InternetAddress.tryParse(bare);
    return ip != null && ip.type == InternetAddressType.IPv6 ? bare : null;
  }

  for (final code in trimmed.codeUnits) {
    if (code <= 0x20 || code >= 0x7F) return null;
  }
  if (_forbiddenHostChars.hasMatch(trimmed)) return null;

  if (trimmed.contains(':')) {
    final ip = InternetAddress.tryParse(trimmed);
    return ip != null && ip.type == InternetAddressType.IPv6 ? trimmed : null;
  }

  final ip = InternetAddress.tryParse(trimmed);
  if (ip != null && ip.type == InternetAddressType.IPv4) {
    return trimmed;
  }

  final dns = trimmed.endsWith('.')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
  if (dns.isEmpty || dns.length > 253) return null;
  if (!_validDnsHostname.hasMatch(dns)) return null;
  return trimmed;
}

final _forbiddenHostChars = RegExp(r'''[;/\\@,"'?#*]''');
final _validDnsHostname = RegExp(
  r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?'
  r'(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*$',
);

/// Normalized proxy type returned by `CFNetworkCopyProxiesForURL`.
enum SystemProxyType { http, https, socks, none, pac, unknown }

/// One proxy entry resolved for a target URL by `CFNetworkCopyProxiesForURL`.
@immutable
class ResolvedProxy {
  const ResolvedProxy({required this.type, this.endpoint});

  final SystemProxyType type;
  final SystemProxyEndpoint? endpoint;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResolvedProxy &&
          type == other.type &&
          endpoint == other.endpoint;

  @override
  int get hashCode => Object.hash(type, endpoint);

  @override
  String toString() => 'ResolvedProxy($type, $endpoint)';
}

/// Immutable snapshot of OS proxy settings read from CFNetwork.
@immutable
class SystemProxySettings {
  SystemProxySettings({
    this.httpProxy,
    this.httpsProxy,
    this.socksProxy,
    List<String> exceptions = const [],
    this.excludeSimpleHostnames = false,
  }) : exceptions = List.unmodifiable(exceptions);

  /// Parses the map returned by the native `getProxySettings` method call.
  factory SystemProxySettings.fromMap(Map<Object?, Object?> map) {
    final rawExceptions = map['exceptions'];
    final exceptions = <String>[
      if (rawExceptions is List<Object?>)
        for (final entry in rawExceptions)
          if (entry is String && entry.trim().isNotEmpty) entry.trim(),
    ];
    return SystemProxySettings(
      httpProxy: SystemProxyEndpoint.tryParse(
        host: map['httpHost'],
        port: map['httpPort'],
      ),
      httpsProxy: SystemProxyEndpoint.tryParse(
        host: map['httpsHost'],
        port: map['httpsPort'],
      ),
      socksProxy: SystemProxyEndpoint.tryParse(
        host: map['socksHost'],
        port: map['socksPort'],
      ),
      exceptions: exceptions,
      excludeSimpleHostnames: map['excludeSimpleHostnames'] == true,
    );
  }

  final SystemProxyEndpoint? httpProxy;
  final SystemProxyEndpoint? httpsProxy;
  final SystemProxyEndpoint? socksProxy;
  final List<String> exceptions;
  final bool excludeSimpleHostnames;

  /// True when an HTTP or HTTPS proxy is enabled.
  bool get hasHttpOrHttpsProxy => httpProxy != null || httpsProxy != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemProxySettings &&
          httpProxy == other.httpProxy &&
          httpsProxy == other.httpsProxy &&
          socksProxy == other.socksProxy &&
          excludeSimpleHostnames == other.excludeSimpleHostnames &&
          listEquals(exceptions, other.exceptions);

  @override
  int get hashCode => Object.hash(
    httpProxy,
    httpsProxy,
    socksProxy,
    excludeSimpleHostnames,
    Object.hashAll(exceptions),
  );

  @override
  String toString() =>
      'SystemProxySettings(http: $httpProxy, https: $httpsProxy, '
      'socks: $socksProxy, exceptions: ${exceptions.length}, '
      'excludeSimpleHostnames: $excludeSimpleHostnames)';
}

/// Native bridge to Darwin `CFNetworkCopySystemProxySettings` and
/// `CFNetworkCopyProxiesForURL`.
///
/// On non-Darwin platforms (or tests without a registered channel), every call
/// safely returns `null` / an empty list without throwing.
class SystemProxy {
  const SystemProxy({MethodChannel? channel})
    : _channel = channel ?? defaultChannel;

  static const MethodChannel defaultChannel = MethodChannel(
    'subtrack/system_proxy',
  );

  final MethodChannel _channel;

  /// Reads the current system proxy settings snapshot, or `null` if
  /// unavailable.
  Future<SystemProxySettings?> getProxySettings() async {
    try {
      final raw = await _channel.invokeMethod<Object?>('getProxySettings');
      if (raw is! Map<Object?, Object?>) return null;
      return SystemProxySettings.fromMap(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Resolves proxies for [uri] via `CFNetworkCopyProxiesForURL`.
  Future<List<ResolvedProxy>> getProxiesForUrl(Uri uri) async {
    try {
      final raw = await _channel.invokeMethod<Object?>(
        'getProxiesForUrl',
        uri.toString(),
      );
      if (raw is! List<Object?>) return const [];
      final results = <ResolvedProxy>[];
      for (final item in raw) {
        if (item is! Map<Object?, Object?>) continue;
        final typeName = item['type'];
        final type = SystemProxyType.values.firstWhere(
          (t) => t.name == typeName,
          orElse: () => SystemProxyType.unknown,
        );
        if (type == SystemProxyType.http ||
            type == SystemProxyType.https ||
            type == SystemProxyType.socks) {
          final endpoint = SystemProxyEndpoint.tryParse(
            host: item['host'],
            port: item['port'],
          );
          if (endpoint == null) continue;
          results.add(ResolvedProxy(type: type, endpoint: endpoint));
        } else {
          results.add(ResolvedProxy(type: type));
        }
      }
      return List.unmodifiable(results);
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }
}
