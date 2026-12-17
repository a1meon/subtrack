import CFNetwork
import Darwin
import Foundation

/// Pure Foundation/CFNetwork proxy resolution shared by iOS 17+ and macOS 14+.
///
/// Uses `CFNetworkCopySystemProxySettings` and `CFNetworkCopyProxiesForURL`
/// (both available on iOS and macOS) while reading dictionary keys as standard
/// CFNetwork string literals so the shared source compiles identically for iOS
/// and macOS (several `kCFNetworkProxies*` C symbols are marked macOS-only in
/// the iOS SDK headers even though the dictionary carries the same keys).
public enum SystemProxyCore {
  private static let httpProbeURL = URL(string: "http://proxy-probe.invalid")!
  private static let httpsProbeURL = URL(string: "https://proxy-probe.invalid")!

  /// Reads the live OS proxy settings dictionary from CFNetwork.
  public static func currentSettingsDictionary() -> [String: Any]? {
    guard let raw = CFNetworkCopySystemProxySettings()?.takeRetainedValue() else {
      return nil
    }
    return raw as? [String: Any]
  }

  /// Returns a normalized, Dart-friendly snapshot of the current OS proxy
  /// configuration.
  public static func currentSnapshot() -> [String: Any] {
    extractSnapshot(from: currentSettingsDictionary())
  }

  /// Resolves the proxies CFNetwork recommends for [urlString] under the
  /// current OS settings.
  public static func resolveCurrentProxies(for urlString: String) -> [[String: Any]] {
    guard let url = URL(string: urlString),
          let scheme = url.scheme?.lowercased(),
          scheme == "http" || scheme == "https" || scheme == "ws" || scheme == "wss",
          let settings = currentSettingsDictionary()
    else {
      return []
    }
    return resolveProxies(for: url, settings: settings)
  }

  /// Resolves proxies for [url] against a specific CFNetwork settings
  /// dictionary via `CFNetworkCopyProxiesForURL`.
  public static func resolveProxies(
    for url: URL,
    settings: [String: Any]
  ) -> [[String: Any]] {
    let cfProxies = CFNetworkCopyProxiesForURL(url as CFURL, settings as CFDictionary)
      .takeRetainedValue()
    guard let rawList = cfProxies as? [[String: Any]] else {
      return []
    }

    var results: [[String: Any]] = []
    for entry in rawList {
      let type = normalizeProxyType(entry[kCFProxyTypeKey as String])
      if type == "none" {
        results.append(["type": "none"])
        continue
      }
      if type == "http" || type == "https" || type == "socks" {
        guard let host = sanitizeHost(entry[kCFProxyHostNameKey as String] as? String),
              let port = intValue(entry[kCFProxyPortNumberKey as String]),
              isValidPort(port)
        else {
          continue
        }
        results.append([
          "type": type,
          "host": host,
          "port": port,
        ])
        continue
      }
      results.append(["type": type])
    }
    return results
  }

  /// Extracts a normalized snapshot from a CFNetwork proxy dictionary.
  ///
  /// When top-level `HTTPProxy` / `HTTPSProxy` keys are absent (for example on
  /// iOS Wi-Fi manual proxy configs where HTTPS may inherit via CFNetwork),
  /// falls back to probing `CFNetworkCopyProxiesForURL`.
  public static func extractSnapshot(from settings: [String: Any]?) -> [String: Any] {
    guard let settings else {
      return [
        "exceptions": [String](),
        "excludeSimpleHostnames": false,
      ]
    }

    var http = readEndpoint(
      from: settings,
      enableKey: "HTTPEnable",
      hostKey: "HTTPProxy",
      portKey: "HTTPPort"
    )
    var https = readEndpoint(
      from: settings,
      enableKey: "HTTPSEnable",
      hostKey: "HTTPSProxy",
      portKey: "HTTPSPort"
    )
    let socks = readEndpoint(
      from: settings,
      enableKey: "SOCKSEnable",
      hostKey: "SOCKSProxy",
      portKey: "SOCKSPort"
    )

    if http == nil {
      http = firstHttpLikeProxy(in: resolveProxies(for: httpProbeURL, settings: settings))
    }
    if https == nil {
      https = firstHttpLikeProxy(in: resolveProxies(for: httpsProbeURL, settings: settings))
    }

    let rawExceptions = settings["ExceptionsList"] as? [Any] ?? []
    let exceptions = rawExceptions.compactMap { item -> String? in
      guard let text = item as? String else { return nil }
      let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
      return trimmed.isEmpty ? nil : trimmed
    }

    var snapshot: [String: Any] = [
      "exceptions": exceptions,
      "excludeSimpleHostnames": boolValue(settings["ExcludeSimpleHostnames"]),
    ]
    if let http {
      snapshot["httpHost"] = http.host
      snapshot["httpPort"] = http.port
    }
    if let https {
      snapshot["httpsHost"] = https.host
      snapshot["httpsPort"] = https.port
    }
    if let socks {
      snapshot["socksHost"] = socks.host
      snapshot["socksPort"] = socks.port
    }
    return snapshot
  }

  /// Validates a proxy hostname or IP literal to reject proxy-directive
  /// injection characters (whitespace, semicolons, slashes, control chars).
  public static func isValidHost(_ raw: String) -> Bool {
    sanitizeHost(raw) != nil
  }

  /// Validates a TCP port number (`1..65535`).
  public static func isValidPort(_ port: Int) -> Bool {
    port >= 1 && port <= 65535
  }

  public static func sanitizeHost(_ raw: String?) -> String? {
    guard let raw else { return nil }
    // Reject CR/LF or control characters even at boundaries before trimming.
    for scalar in raw.unicodeScalars {
      if scalar.value < 0x20 || scalar.value >= 0x7F {
        return nil
      }
    }
    let trimmed = raw.trimmingCharacters(in: .whitespaces)
    guard !trimmed.isEmpty, trimmed.utf8.count <= 255 else { return nil }

    // Strip optional brackets around IPv6 literals.
    let candidate: String
    if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") {
      candidate = String(trimmed.dropFirst().dropLast())
      guard !candidate.isEmpty, isValidIPv6(candidate) else { return nil }
      return candidate
    }

    // Reject control characters, whitespace, or proxy directive separators.
    for scalar in trimmed.unicodeScalars {
      if scalar.value <= 0x20 || scalar.value >= 0x7F {
        return nil
      }
      switch scalar {
      case ";", "/", "\\", "@", ",", "\"", "'", "?", "#", "*":
        return nil
      default:
        break
      }
    }

    if trimmed.contains(":") {
      return isValidIPv6(trimmed) ? trimmed : nil
    }
    if isValidIPv4(trimmed) {
      return trimmed
    }
    return isValidDnsHostname(trimmed) ? trimmed : nil
  }

  private static func readEndpoint(
    from settings: [String: Any],
    enableKey: String,
    hostKey: String,
    portKey: String
  ) -> (host: String, port: Int)? {
    guard boolValue(settings[enableKey]),
          let host = sanitizeHost(settings[hostKey] as? String),
          let port = intValue(settings[portKey]),
          isValidPort(port)
    else {
      return nil
    }
    return (host, port)
  }

  private static func firstHttpLikeProxy(
    in proxies: [[String: Any]]
  ) -> (host: String, port: Int)? {
    for entry in proxies {
      guard let type = entry["type"] as? String else { continue }
      if type == "none" {
        return nil
      }
      if (type == "http" || type == "https"),
         let host = sanitizeHost(entry["host"] as? String),
         let port = intValue(entry["port"]),
         isValidPort(port)
      {
        return (host, port)
      }
    }
    return nil
  }

  private static func normalizeProxyType(_ value: Any?) -> String {
    guard let raw = value as? String else { return "unknown" }
    if raw == (kCFProxyTypeHTTP as String) { return "http" }
    if raw == (kCFProxyTypeHTTPS as String) { return "https" }
    if raw == (kCFProxyTypeSOCKS as String) { return "socks" }
    if raw == (kCFProxyTypeNone as String) { return "none" }
    if raw == (kCFProxyTypeAutoConfigurationURL as String)
      || raw == (kCFProxyTypeAutoConfigurationJavaScript as String)
    {
      return "pac"
    }
    return "unknown"
  }

  private static func boolValue(_ value: Any?) -> Bool {
    if let b = value as? Bool { return b }
    if let n = value as? NSNumber { return n.intValue != 0 }
    return false
  }

  private static func intValue(_ value: Any?) -> Int? {
    if let i = value as? Int { return i }
    if let n = value as? NSNumber { return n.intValue }
    if let s = value as? String { return Int(s) }
    return nil
  }

  private static func isValidIPv4(_ host: String) -> Bool {
    var addr = in_addr()
    return host.withCString { inet_pton(AF_INET, $0, &addr) == 1 }
  }

  private static func isValidIPv6(_ host: String) -> Bool {
    var addr = in6_addr()
    return host.withCString { inet_pton(AF_INET6, $0, &addr) == 1 }
  }

  private static func isValidDnsHostname(_ host: String) -> Bool {
    let trimmed = host.hasSuffix(".") ? String(host.dropLast()) : host
    guard !trimmed.isEmpty, trimmed.utf8.count <= 253 else { return false }
    let labels = trimmed.split(separator: ".", omittingEmptySubsequences: false)
    for label in labels {
      guard !label.isEmpty, label.count <= 63 else { return false }
      guard let first = label.first, let last = label.last,
            first != "-", last != "-"
      else {
        return false
      }
      for scalar in label.unicodeScalars {
        let isAlphaNum =
          (scalar.value >= 0x30 && scalar.value <= 0x39)
          || (scalar.value >= 0x41 && scalar.value <= 0x5A)
          || (scalar.value >= 0x61 && scalar.value <= 0x7A)
        if !isAlphaNum && scalar != "-" {
          return false
        }
      }
    }
    return true
  }
}
