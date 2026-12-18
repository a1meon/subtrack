import Foundation

/// Canonical `https://host[:port]` origin construction and comparison.
///
/// Used natively with `WKFrameInfo.securityOrigin` and `WKWebView.url` so
/// credential capture and autofill never trust JS-reported origins.
enum CanonicalOrigin {
  /// Normalizes an authoritative origin triple into `https://host` (when port
  /// is nil, 0, or 443) or `https://host:port`. Rejects non-HTTPS schemes,
  /// empty/malformed hosts, and out-of-range ports.
  static func normalize(scheme: String?, host: String?, port: Int?) -> String? {
    guard scheme?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "https" else {
      return nil
    }
    guard let rawHost = host?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
      !rawHost.isEmpty,
      !rawHost.contains("/"),
      !rawHost.contains("@"),
      !rawHost.contains(" "),
      !rawHost.contains("\t"),
      !rawHost.contains("\n"),
      !rawHost.contains("\r")
    else {
      return nil
    }
    if let port {
      if port == 0 || port == 443 {
        return "https://\(rawHost)"
      }
      guard port > 0 && port <= 65535 else { return nil }
      return "https://\(rawHost):\(port)"
    }
    return "https://\(rawHost)"
  }

  /// Extracts a canonical HTTPS origin from a `URL`.
  static func from(url: URL?) -> String? {
    guard let url else { return nil }
    return normalize(scheme: url.scheme, host: url.host, port: url.port)
  }

  /// Parses an expected origin string (e.g. from Dart) and verifies exact
  /// equality against [actualOrigin]. Both must be valid canonical HTTPS
  /// origins.
  static func matches(_ actualOrigin: String?, expected expectedOrigin: String) -> Bool {
    guard let actual = actualOrigin,
      let normalizedActual = from(url: URL(string: actual)),
      let normalizedExpected = from(url: URL(string: expectedOrigin))
    else {
      return false
    }
    return normalizedActual == normalizedExpected
  }
}

/// Restricted third-party OAuth identity providers that refuse or break inside
/// embedded WebViews and must be explicitly blocked with user guidance.
enum ThirdPartyAuthPolicy {
  static let blockedHosts: [String] = [
    "accounts.google.com",
    "appleid.apple.com",
    "login.microsoftonline.com",
    "login.live.com",
    "github.com",
  ]

  /// Returns the normalized blocked host (lowercased) when [url] targets one
  /// of the restricted third-party OAuth providers or any of their subdomains.
  static func blockedProviderHost(for url: URL?) -> String? {
    blockedProviderHost(forHost: url?.host)
  }

  /// Returns the normalized blocked host when [rawHost] matches a restricted
  /// provider host or one of its subdomains (case-insensitive).
  static func blockedProviderHost(forHost rawHost: String?) -> String? {
    guard let host = rawHost?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
      !host.isEmpty
    else {
      return nil
    }
    for blocked in blockedHosts {
      if host == blocked || host.hasSuffix(".\(blocked)") {
        return host
      }
    }
    return nil
  }
}

/// Pure navigation decision for the visible login WebView.
enum LoginNavigationDecision: Equatable {
  case allow
  case cancel
  case blockThirdParty(providerHost: String)
}

/// Navigation policy shared by main frame, subframes, and pop-up windows.
enum LoginNavigationPolicy {
  /// Decides how to handle a `WKNavigationAction` or `createWebViewWith`
  /// request:
  /// - Subframes (`hasTargetFrame == true && !targetIsMainFrame`) are always
  ///   allowed so legitimate embedded verification frames render for user
  ///   interaction.
  /// - Pop-ups (`hasTargetFrame == false`) and main-frame navigations check
  ///   [ThirdPartyAuthPolicy] first (blocking restricted OAuth hosts with
  ///   notification even if listed in [allowlist]), then enforce [allowlist].
  static func decide(
    url: URL?,
    hasTargetFrame: Bool,
    targetIsMainFrame: Bool,
    allowlist: HostAllowlist
  ) -> LoginNavigationDecision {
    if hasTargetFrame && !targetIsMainFrame {
      return .allow
    }
    if let blocked = ThirdPartyAuthPolicy.blockedProviderHost(for: url) {
      return .blockThirdParty(providerHost: blocked)
    }
    if !hasTargetFrame {
      // Allow `window.open()` with no initial URL or `about:blank`; the pop-up
      // WebView enforces this same policy on its subsequent navigation.
      if url == nil || url?.absoluteString.isEmpty == true {
        return .allow
      }
    }
    return allowlist.allows(url) ? .allow : .cancel
  }
}

/// Validated event parsed from a main-frame `WKScriptMessage` payload.
enum LoginScriptEvent: Equatable {
  case formDetected(origin: String, hasPasswordField: Bool)
  case credentialSubmitted(origin: String, username: String, password: String)
}

/// Validates script messages from the injected login-bridge JS using only
/// native frame metadata (`isMainFrame` and `securityOrigin`).
enum LoginScriptMessageValidator {
  static func parse(
    isMainFrame: Bool,
    scheme: String?,
    host: String?,
    port: Int?,
    body: Any?
  ) -> LoginScriptEvent? {
    guard isMainFrame,
      let origin = CanonicalOrigin.normalize(scheme: scheme, host: host, port: port),
      let dict = body as? [String: Any],
      let type = dict["type"] as? String
    else {
      return nil
    }
    switch type {
    case "loginFormDetected":
      guard let hasPasswordField = dict["hasPasswordField"] as? Bool else {
        return nil
      }
      return .formDetected(origin: origin, hasPasswordField: hasPasswordField)
    case "credentialSubmitted":
      guard let rawUsername = dict["username"] as? String,
        let password = dict["password"] as? String
      else {
        return nil
      }
      let username = rawUsername.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !username.isEmpty, !password.isEmpty else {
        return nil
      }
      return .credentialSubmitted(origin: origin, username: username, password: password)
    default:
      return nil
    }
  }
}
