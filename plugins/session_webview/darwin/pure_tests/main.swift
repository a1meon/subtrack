// Unit tests for the Foundation-only parts of session_webview (JSONPath,
// HostAllowlist, StepExtraction, LoginSecurityPolicy) and the web view
// configuration built by SessionDataStores. They need no Flutter host:
//   plugins/session_webview/darwin/pure_tests/run.sh
import Foundation
import WebKit

/// Stands in for the Pigeon-generated type, which needs Flutter.
struct PigeonError: Error {
  let code: String
  let message: String?
  let details: Any?
}

var failures = 0
var checks = 0

func expect(_ condition: @autoclosure () -> Bool, _ label: String, line: Int = #line) {
  checks += 1
  if !condition() {
    failures += 1
    print("FAIL line \(line): \(label)")
  }
}

func leaksToken(_ value: Any?) -> Bool {
  guard let value else { return false }
  guard JSONSerialization.isValidJSONObject(["v": value]),
    let data = try? JSONSerialization.data(withJSONObject: ["v": value])
  else { return "\(value)".contains("secret-token") }
  return String(decoding: data, as: UTF8.self).contains("secret-token")
}

// MARK: StepExtraction

let source: [String: Any] = [
  "_status": 200,
  "accessToken": "secret-token",
  "user": ["name": "Ann"],
]
let sensitiveKeys: Set<String> = ["accessToken"]
func run(_ paths: [String: String]) -> (values: [String: Any], sensitive: Set<String>) {
  StepExtraction.extract(source: source, sensitiveKeys: sensitiveKeys, paths: paths)
}

do {  // `$` returns the source without sensitive keys
  let r = run(["all": "$"])
  let all = r.values["all"] as? [String: Any]
  expect(all != nil, "$ returns an object")
  expect(all?["accessToken"] == nil, "$ drops accessToken")
  expect((all?["_status"] as? Int) == 200, "$ keeps other keys")
  expect(!leaksToken(r.values["all"]), "$ does not leak")
  expect(r.sensitive.isEmpty, "$ result not sensitive")
}

do {  // wildcard spellings cannot reach sensitive keys
  let r = run(["a": "$.*", "b": "$['*']", "c": "$.user"])
  expect(!leaksToken(r.values["a"]), "$.* does not leak")
  expect(!leaksToken(r.values["b"]), "$['*'] does not leak")
  expect(!leaksToken(r.values["c"]), "$.user does not leak")
  expect(r.sensitive.isEmpty, "wildcards not marked sensitive")
}

do {  // explicit references are allowed but marked sensitive
  let r = run(["tok": "$.accessToken", "tok2": "$['accessToken']", "name": "$.user.name"])
  expect((r.values["tok"] as? String) == "secret-token", "explicit path reads the value")
  expect((r.values["tok2"] as? String) == "secret-token", "bracket path reads the value")
  expect(r.sensitive == ["tok", "tok2"], "explicit references are sensitive")
  expect((r.values["name"] as? String) == "Ann", "normal path works")
}

do {  // extract field validation
  expect(StepExtraction.paths(nil) == [:], "missing extract is empty")
  expect(StepExtraction.paths(["a": "$.x"]) == ["a": "$.x"], "valid extract")
  expect(StepExtraction.paths(["a": 1]) == nil, "non-string path rejected")
  expect(StepExtraction.paths(["$.x"]) == nil, "array rejected")
  expect(StepExtraction.paths("$.x") == nil, "string rejected")
  expect(StepExtraction.paths(["a": "x.y"]) == nil, "path without $ rejected")
  expect(StepExtraction.paths(["a": "$..deep"]) == nil, "recursive descent rejected")
}

// MARK: JSONPath

do {
  let root: [String: Any] = ["a": ["b": [10, 20]], "c d": true]
  expect((JSONPath.evaluate("$.a.b[1]", in: root) as? Int) == 20, "index")
  expect((JSONPath.evaluate("$.a.b[-1]", in: root) as? Int) == 20, "negative index")
  expect((JSONPath.evaluate("$['c d']", in: root) as? Bool) == true, "quoted key")
  expect(JSONPath.evaluate("$.a.b[5]", in: root) == nil, "out of range")
  expect(JSONPath.evaluate("$.missing.x", in: root) == nil, "missing key")
}

// MARK: HostAllowlist

do {
  let list = HostAllowlist(["chatgpt.com", "*.openai.com"])
  expect(list.allows(URL(string: "https://chatgpt.com/x")), "exact host")
  expect(list.allows(URL(string: "https://CHATGPT.com/")), "case-insensitive")
  expect(list.allows(URL(string: "https://auth.openai.com/")), "wildcard subdomain")
  expect(!list.allows(URL(string: "https://openai.com/")), "wildcard excludes apex")
  expect(!list.allows(URL(string: "https://evilopenai.com/")), "suffix trick")
  expect(!list.allows(URL(string: "http://chatgpt.com/")), "http refused")
  expect(!list.allows(URL(string: "https://chatgpt.com.evil.io/")), "prefix trick")
  expect(list.allows(URL(string: "about:blank")), "about:blank")
  expect(!list.allows(nil), "nil URL")
}

// MARK: CanonicalOrigin

do {
  expect(
    CanonicalOrigin.normalize(scheme: "https", host: "ChatGPT.COM", port: 0) == "https://chatgpt.com",
    "port 0 normalized to default https"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "HTTPS", host: "chatgpt.com", port: 443) == "https://chatgpt.com",
    "port 443 normalized to default https"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "https", host: "auth.openai.com", port: nil)
      == "https://auth.openai.com",
    "nil port normalized"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "https", host: "auth.openai.com", port: 8443)
      == "https://auth.openai.com:8443",
    "custom port preserved"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "http", host: "chatgpt.com", port: 80) == nil,
    "http rejected"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "file", host: "localhost", port: 0) == nil,
    "file scheme rejected"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "about", host: "blank", port: 0) == nil,
    "about scheme rejected"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "https", host: "", port: 0) == nil,
    "empty host rejected"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "https", host: "evil.com/path", port: 0) == nil,
    "host with slash rejected"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "https", host: "a@b.com", port: 0) == nil,
    "host with @ rejected"
  )
  expect(
    CanonicalOrigin.normalize(scheme: "https", host: "chatgpt.com", port: 70000) == nil,
    "out-of-range port rejected"
  )
  expect(
    CanonicalOrigin.from(url: URL(string: "https://Auth.OpenAI.com:443/u/login?state=1"))
      == "https://auth.openai.com",
    "from(url:) strips path/query and normalizes default 443"
  )
  expect(
    CanonicalOrigin.from(url: URL(string: "https://auth.openai.com:8443/u/login"))
      == "https://auth.openai.com:8443",
    "from(url:) keeps custom port"
  )
  expect(
    CanonicalOrigin.matches("https://chatgpt.com", expected: "https://CHATGPT.com:443"),
    "origin match ignores case and explicit 443"
  )
  expect(
    !CanonicalOrigin.matches("https://chatgpt.com", expected: "https://auth.openai.com"),
    "cross-origin rejected"
  )
  expect(
    !CanonicalOrigin.matches("https://chatgpt.com:8443", expected: "https://chatgpt.com"),
    "different port rejected"
  )
  expect(
    !CanonicalOrigin.matches("http://chatgpt.com", expected: "http://chatgpt.com"),
    "http match rejected"
  )
}

// MARK: ThirdPartyAuthPolicy

do {
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(for: URL(string: "https://accounts.google.com/o/oauth2"))
      == "accounts.google.com",
    "Google OAuth blocked"
  )
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(for: URL(string: "https://ID.ACCOUNTS.GOOGLE.COM/v3"))
      == "id.accounts.google.com",
    "Google OAuth subdomain blocked (case-insensitive)"
  )
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(for: URL(string: "https://appleid.apple.com/auth"))
      == "appleid.apple.com",
    "Apple OAuth blocked"
  )
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(
      for: URL(string: "https://login.microsoftonline.com/common/oauth2"))
      == "login.microsoftonline.com",
    "Microsoft OAuth blocked"
  )
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(for: URL(string: "https://login.live.com/oauth20"))
      == "login.live.com",
    "Live OAuth blocked"
  )
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(for: URL(string: "https://github.com/login/oauth"))
      == "github.com",
    "GitHub OAuth blocked"
  )
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(for: URL(string: "https://api.github.com/user"))
      == "api.github.com",
    "GitHub subdomain blocked"
  )
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(for: URL(string: "https://evilgithub.com/login")) == nil,
    "suffix trick not treated as GitHub"
  )
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(for: URL(string: "https://github.com.evil.io/login"))
      == nil,
    "prefix trick not treated as GitHub"
  )
  expect(
    ThirdPartyAuthPolicy.blockedProviderHost(for: URL(string: "https://chatgpt.com/auth/login"))
      == nil,
    "normal platform login allowed"
  )
}

// MARK: LoginNavigationPolicy

do {
  // Even if a rule allowlist contains accounts.google.com, third-party OAuth
  // must still be blocked with explicit notification.
  let list = HostAllowlist(["chatgpt.com", "*.openai.com", "accounts.google.com"])

  expect(
    LoginNavigationPolicy.decide(
      url: URL(string: "https://challenges.cloudflare.com/cdn-cgi/challenge"),
      hasTargetFrame: true,
      targetIsMainFrame: false,
      allowlist: list
    ) == .allow,
    "subframe verification iframe is always allowed"
  )
  expect(
    LoginNavigationPolicy.decide(
      url: URL(string: "https://auth.openai.com/popup"),
      hasTargetFrame: false,
      targetIsMainFrame: false,
      allowlist: list
    ) == .allow,
    "targetFrame == nil for allowed host proceeds to createWebViewWith"
  )
  expect(
    LoginNavigationPolicy.decide(
      url: nil,
      hasTargetFrame: false,
      targetIsMainFrame: false,
      allowlist: list
    ) == .allow,
    "targetFrame == nil with nil URL (window.open()) proceeds to createWebViewWith"
  )
  expect(
    LoginNavigationPolicy.decide(
      url: URL(string: "about:blank"),
      hasTargetFrame: false,
      targetIsMainFrame: false,
      allowlist: list
    ) == .allow,
    "targetFrame == nil with about:blank proceeds to createWebViewWith"
  )
  expect(
    LoginNavigationPolicy.decide(
      url: URL(string: "https://accounts.google.com/o/oauth2/auth"),
      hasTargetFrame: false,
      targetIsMainFrame: false,
      allowlist: list
    ) == .blockThirdParty(providerHost: "accounts.google.com"),
    "targetFrame == nil hitting restricted OAuth returns blockThirdParty"
  )
  expect(
    LoginNavigationPolicy.decide(
      url: URL(string: "https://accounts.google.com/o/oauth2/auth"),
      hasTargetFrame: true,
      targetIsMainFrame: true,
      allowlist: list
    ) == .blockThirdParty(providerHost: "accounts.google.com"),
    "main frame hitting restricted OAuth returns blockThirdParty even if allowlisted"
  )
  expect(
    LoginNavigationPolicy.decide(
      url: URL(string: "https://unlisted.example.com/"),
      hasTargetFrame: false,
      targetIsMainFrame: false,
      allowlist: list
    ) == .cancel,
    "targetFrame == nil for unlisted host is cancelled"
  )
  expect(
    LoginNavigationPolicy.decide(
      url: URL(string: "https://unlisted.example.com/"),
      hasTargetFrame: true,
      targetIsMainFrame: true,
      allowlist: list
    ) == .cancel,
    "main frame for unlisted host is cancelled"
  )
  expect(
    LoginNavigationPolicy.decide(
      url: URL(string: "https://chatgpt.com/"),
      hasTargetFrame: true,
      targetIsMainFrame: true,
      allowlist: list
    ) == .allow,
    "main frame for allowlisted host is allowed"
  )
}

// MARK: LoginScriptMessageValidator

do {
  expect(
    LoginScriptMessageValidator.parse(
      isMainFrame: false,
      scheme: "https",
      host: "chatgpt.com",
      port: 0,
      body: ["type": "loginFormDetected", "hasPasswordField": true]
    ) == nil,
    "subframe script message is dropped"
  )
  expect(
    LoginScriptMessageValidator.parse(
      isMainFrame: true,
      scheme: "http",
      host: "chatgpt.com",
      port: 80,
      body: ["type": "loginFormDetected", "hasPasswordField": true]
    ) == nil,
    "http origin script message is dropped"
  )
  expect(
    LoginScriptMessageValidator.parse(
      isMainFrame: true,
      scheme: "https",
      host: "Auth.OpenAI.com",
      port: 443,
      body: [
        "type": "loginFormDetected",
        "origin": "https://spoofed.example.com",
        "hasPasswordField": true,
      ]
    ) == .formDetected(origin: "https://auth.openai.com", hasPasswordField: true),
    "native securityOrigin overrides any JS-supplied origin"
  )
  expect(
    LoginScriptMessageValidator.parse(
      isMainFrame: true,
      scheme: "https",
      host: "auth.openai.com",
      port: 8443,
      body: [
        "type": "credentialSubmitted",
        "username": "  alice@example.com  ",
        "password": "s3cr3t",
      ]
    )
      == .credentialSubmitted(
        origin: "https://auth.openai.com:8443",
        username: "alice@example.com",
        password: "s3cr3t"
      ),
    "valid main-frame credential submission parsed with canonical origin"
  )
  expect(
    LoginScriptMessageValidator.parse(
      isMainFrame: true,
      scheme: "https",
      host: "auth.openai.com",
      port: 443,
      body: [
        "type": "credentialSubmitted",
        "username": "alice@example.com",
        "password": "",
      ]
    ) == nil,
    "empty password rejected"
  )
  expect(
    LoginScriptMessageValidator.parse(
      isMainFrame: true,
      scheme: "https",
      host: "auth.openai.com",
      port: 443,
      body: [
        "type": "credentialSubmitted",
        "username": "   ",
        "password": "s3cr3t",
      ]
    ) == nil,
    "blank username rejected"
  )
}

// MARK: KeychainStore (live unsigned macOS Keychain fallback round-trip)

#if os(macOS)
  do {
    let service = "app.subtrack.subtrack.pure_tests.\(ProcessInfo.processInfo.processIdentifier)"
    let store = KeychainStore(service: service)
    defer { try? store.deleteAllSecrets() }

    expect(store.isAvailable(), "unsigned macOS binary falls back to login Keychain cleanly")
    expect(!store.usesDataProtectionKeychain, "unsigned pure_tests binary detected -34018 fallback")

    do {
      let missing = try store.readSecret(key: "k1")
      expect(missing == nil, "missing key returns nil")

      try store.writeSecret(key: "k1", value: "first-secret-value")
      let read1 = try store.readSecret(key: "k1")
      expect(read1 == "first-secret-value", "add + read round-trip")

      try store.writeSecret(key: "k1", value: "updated-secret-value")
      let readUpdated = try store.readSecret(key: "k1")
      expect(readUpdated == "updated-secret-value", "update + read round-trip")

      try store.writeSecret(key: "k2", value: "second-secret-value")
      try store.writeSecret(key: "k3", value: "third-secret-value")
      let read2 = try store.readSecret(key: "k2")
      let read3 = try store.readSecret(key: "k3")
      expect(read2 == "second-secret-value", "second key stored")
      expect(read3 == "third-secret-value", "third key stored")

      try store.deleteSecret(key: "k2")
      let afterDel2 = try store.readSecret(key: "k2")
      let afterDel1 = try store.readSecret(key: "k1")
      expect(afterDel2 == nil, "deleteSecret removes target key")
      expect(afterDel1 == "updated-secret-value", "deleteSecret preserves other keys")

      try store.deleteSecret(key: "nonexistent-key")
      expect(true, "deleteSecret on missing key is a no-op")

      try store.deleteAllSecrets()
      let cleared1 = try store.readSecret(key: "k1")
      let cleared3 = try store.readSecret(key: "k3")
      expect(cleared1 == nil, "deleteAllSecrets removes k1")
      expect(cleared3 == nil, "deleteAllSecrets removes k3")
    } catch {
      expect(false, "KeychainStore round-trip threw unexpected error: \(error)")
    }
  }
#endif

// MARK: SessionDataStores

MainActor.assumeIsolated {  // keeps the system User-Agent (docs/architecture.md §7.2)
  // Fixed id: WebKit creates a directory per store, so reuse the same one.
  let id = UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
  let config = SessionDataStores.configuration(for: id)
  let system = WKWebViewConfiguration()
  expect(
    config.applicationNameForUserAgent == system.applicationNameForUserAgent,
    "configuration leaves applicationNameForUserAgent at the system default")
}

print("\(checks - failures)/\(checks) checks passed")
exit(failures == 0 ? 0 : 1)
