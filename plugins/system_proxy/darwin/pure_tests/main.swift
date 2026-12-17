import CFNetwork
import Foundation

var failures = 0

func expect(_ condition: Bool, _ message: String) {
  if !condition {
    fputs("FAIL: \(message)\n", stderr)
    failures += 1
  }
}

// 1. Live CFNetworkCopySystemProxySettings & CFNetworkCopyProxiesForURL execute safely.
let liveSnapshot = SystemProxyCore.currentSnapshot()
expect(liveSnapshot["exceptions"] is [String], "liveSnapshot has exceptions array")
expect(liveSnapshot["excludeSimpleHostnames"] is Bool, "liveSnapshot has excludeSimpleHostnames bool")
let liveProxies = SystemProxyCore.resolveCurrentProxies(for: "https://example.com")
expect(liveProxies.count >= 0, "resolveCurrentProxies succeeded")

// 2. Synthetic CFNetwork settings dictionary: HTTP + HTTPS + SOCKS + ExceptionsList.
let synthetic: [String: Any] = [
  "HTTPEnable": 1,
  "HTTPProxy": "127.0.0.1",
  "HTTPPort": 7890,
  "HTTPSEnable": 1,
  "HTTPSProxy": "proxy.corp.example",
  "HTTPSPort": 8443,
  "SOCKSEnable": 1,
  "SOCKSProxy": "127.0.0.1",
  "SOCKSPort": 7891,
  "ExceptionsList": ["*.local", "169.254/16", "localhost", "127.0.0.1"],
  "ExcludeSimpleHostnames": 1,
]
let extracted = SystemProxyCore.extractSnapshot(from: synthetic)
expect(extracted["httpHost"] as? String == "127.0.0.1", "httpHost extracted")
expect(extracted["httpPort"] as? Int == 7890, "httpPort extracted")
expect(extracted["httpsHost"] as? String == "proxy.corp.example", "httpsHost extracted")
expect(extracted["httpsPort"] as? Int == 8443, "httpsPort extracted")
expect(extracted["socksHost"] as? String == "127.0.0.1", "socksHost extracted")
expect(extracted["socksPort"] as? Int == 7891, "socksPort extracted")
expect(extracted["excludeSimpleHostnames"] as? Bool == true, "excludeSimpleHostnames extracted")
expect(
  (extracted["exceptions"] as? [String]) == ["*.local", "169.254/16", "localhost", "127.0.0.1"],
  "exceptions extracted"
)

// 3. CFNetworkCopyProxiesForURL against synthetic settings.
let httpsProxies = SystemProxyCore.resolveProxies(
  for: URL(string: "https://api.supabase.co/rest/v1")!,
  settings: synthetic
)
expect(httpsProxies.first?["type"] as? String == "https", "CFNetworkCopyProxiesForURL returns https proxy")
expect(httpsProxies.first?["host"] as? String == "proxy.corp.example", "CFNetworkCopyProxiesForURL returns https host")
expect(httpsProxies.first?["port"] as? Int == 8443, "CFNetworkCopyProxiesForURL returns https port")

let bypassedProxies = SystemProxyCore.resolveProxies(
  for: URL(string: "http://printer.local/status")!,
  settings: synthetic
)
expect(bypassedProxies.first?["type"] as? String == "none", "CFNetworkCopyProxiesForURL bypasses *.local")

// 4. Disabled proxies are omitted.
let disabled: [String: Any] = [
  "HTTPEnable": 0,
  "HTTPProxy": "127.0.0.1",
  "HTTPPort": 7890,
]
let extractedDisabled = SystemProxyCore.extractSnapshot(from: disabled)
expect(extractedDisabled["httpHost"] == nil, "disabled HTTP proxy omitted")
expect(extractedDisabled["httpsHost"] == nil, "absent HTTPS proxy omitted")

// 5. Invalid host/port injection defense.
let malicious: [String: Any] = [
  "HTTPEnable": 1,
  "HTTPProxy": "127.0.0.1:7890; PROXY evil.test",
  "HTTPPort": 7890,
  "HTTPSEnable": 1,
  "HTTPSProxy": "valid.proxy.test",
  "HTTPSPort": 70000,
]
let extractedMalicious = SystemProxyCore.extractSnapshot(from: malicious)
expect(extractedMalicious["httpHost"] == nil, "malicious semicolon host rejected")
expect(extractedMalicious["httpsHost"] == nil, "out-of-range port rejected")

expect(SystemProxyCore.sanitizeHost("[::1]") == "::1", "bracketed IPv6 accepted")
expect(SystemProxyCore.sanitizeHost("2001:db8::1") == "2001:db8::1", "raw IPv6 accepted")
expect(SystemProxyCore.sanitizeHost("bad host\r\n") == nil, "whitespace/CRLF rejected")
expect(SystemProxyCore.isValidPort(1), "port 1 valid")
expect(SystemProxyCore.isValidPort(65535), "port 65535 valid")
expect(!SystemProxyCore.isValidPort(0), "port 0 invalid")
expect(!SystemProxyCore.isValidPort(65536), "port 65536 invalid")

if failures > 0 {
  fputs("\(failures) test(s) failed\n", stderr)
  exit(1)
}
print("All system_proxy pure Swift tests passed.")
