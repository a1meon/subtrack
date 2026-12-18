import 'dart:io' show InternetAddress, InternetAddressType;

/// Result of validating an outbound HTTPS URL against scheme & SSRF guards.
class UrlGuardResult {
  const UrlGuardResult.valid(this.uri) : errorReason = null;

  const UrlGuardResult.invalid(this.errorReason) : uri = null;

  final Uri? uri;
  final String? errorReason;

  bool get isValid => uri != null;
}

/// Enforces `https://` and basic SSRF protections for user-supplied outbound
/// URLs (VPN subscription links and V2Board panel domains).
///
/// Rejects non-HTTPS schemes, embedded userinfo, loopback/private/link-local/
/// multicast/CGNAT literal IP addresses, and local hostnames (`localhost`,
/// `*.local`, `*.internal`). Never echoes URL paths or query tokens in error
/// strings.
abstract final class SsrfUrlGuard {
  /// Validates [rawUrl]. Set [allowInsecureLoopback] ONLY in offline unit
  /// tests talking to a local mock `HttpServer`.
  static UrlGuardResult validateUrl(
    String rawUrl, {
    bool allowInsecureLoopback = false,
  }) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return const UrlGuardResult.invalid('URL 不能为空');
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return const UrlGuardResult.invalid('URL 格式无效');
    }
    return validateUri(uri, allowInsecureLoopback: allowInsecureLoopback);
  }

  /// Validates a parsed [uri].
  static UrlGuardResult validateUri(
    Uri uri, {
    bool allowInsecureLoopback = false,
  }) {
    final scheme = uri.scheme.toLowerCase();
    final host = _normalizeHost(uri.host);
    if (host.isEmpty) {
      return const UrlGuardResult.invalid('URL 缺少有效主机名');
    }
    if (uri.userInfo.isNotEmpty) {
      return const UrlGuardResult.invalid('URL 不允许包含内嵌账号密码');
    }
    if (host.contains('*')) {
      return const UrlGuardResult.invalid('主机名不允许包含通配符');
    }

    if (allowInsecureLoopback &&
        (scheme == 'http' || scheme == 'https') &&
        _isLoopbackHost(host)) {
      return UrlGuardResult.valid(uri);
    }

    if (scheme != 'https') {
      return const UrlGuardResult.invalid('仅支持 HTTPS 链接');
    }
    if (isForbiddenHost(host)) {
      return const UrlGuardResult.invalid('不允许访问本地或内网地址');
    }
    return UrlGuardResult.valid(uri);
  }

  /// Returns `true` when [host] is a loopback, private, link-local, multicast,
  /// CGNAT, or local-network hostname/IP literal.
  static bool isForbiddenHost(String rawHost) {
    final host = _normalizeHost(rawHost);
    if (host.isEmpty) return true;
    if (_isLoopbackHost(host)) return true;
    if (host.endsWith('.local') ||
        host.endsWith('.internal') ||
        host.endsWith('.home.arpa') ||
        host.endsWith('.lan') ||
        host == 'local') {
      return true;
    }

    final ip = InternetAddress.tryParse(host);
    if (ip != null) {
      return _isForbiddenIp(ip);
    }

    // Require at least two DNS labels (rejects single-label intranet hosts).
    final labels = host.split('.');
    if (labels.length < 2) return true;
    return false;
  }

  /// Returns a log-safe representation containing only scheme and host
  /// (never path, query, fragment, or userinfo).
  static String redactUriForLog(Uri uri) =>
      '${uri.scheme.toLowerCase()}://${_normalizeHost(uri.host)}';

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

  static bool _isLoopbackHost(String host) {
    if (host == 'localhost' || host.endsWith('.localhost')) return true;
    final ip = InternetAddress.tryParse(host);
    if (ip == null) return false;
    if (ip.type == InternetAddressType.IPv4) {
      return ip.rawAddress[0] == 127;
    }
    return ip.isLoopback;
  }

  static bool _isForbiddenIp(InternetAddress ip) {
    final bytes = ip.rawAddress;
    if (ip.type == InternetAddressType.IPv4) {
      return _isForbiddenIpv4Bytes(bytes[0], bytes[1], bytes[2], bytes[3]);
    }

    // IPv6
    if (ip.isLoopback || ip.isLinkLocal || ip.isMulticast) return true;
    // Unspecified `::`
    if (bytes.every((b) => b == 0)) return true;
    // Unique local addresses `fc00::/7` (fc00..fdff)
    if ((bytes[0] & 0xFE) == 0xFC) return true;
    // Link-local `fe80::/10`
    if (bytes[0] == 0xFE && (bytes[1] & 0xC0) == 0x80) return true;
    // IPv4-mapped IPv6 `::ffff:a.b.c.d`
    final isV4Mapped =
        bytes.sublist(0, 10).every((b) => b == 0) &&
        bytes[10] == 0xFF &&
        bytes[11] == 0xFF;
    if (isV4Mapped) {
      return _isForbiddenIpv4Bytes(bytes[12], bytes[13], bytes[14], bytes[15]);
    }
    return false;
  }

  static bool _isForbiddenIpv4Bytes(int b0, int b1, int b2, int b3) {
    if (b0 == 0) return true; // 0.0.0.0/8 (unspecified / current network)
    if (b0 == 10) return true; // 10.0.0.0/8 (RFC 1918 private)
    if (b0 == 127) return true; // 127.0.0.0/8 (loopback)
    if (b0 == 169 && b1 == 254)
      return true; // 169.254.0.0/16 (link-local / IMDS)
    if (b0 == 172 && b1 >= 16 && b1 <= 31) return true; // 172.16.0.0/12 private
    if (b0 == 192 && b1 == 168) return true; // 192.168.0.0/16 private
    if (b0 == 100 && b1 >= 64 && b1 <= 127) return true; // 100.64.0.0/10 CGNAT
    if (b0 >= 224) return true; // 224.0.0.0/4 multicast & 240.0.0.0/4 reserved
    return false;
  }
}
