import Foundation

/// Host allowlist of a reader rule (docs/architecture.md §3.3).
///
/// Entries are exact hosts (`chatgpt.com`) or a wildcard for subdomains
/// (`*.openai.com`, which does not match `openai.com` itself). Only `https`
/// URLs are allowed; `about:blank` is always allowed (empty pages).
struct HostAllowlist {
  private let exact: Set<String>
  private let suffixes: [String]

  init(_ hosts: [String]) {
    var exact = Set<String>()
    var suffixes = [String]()
    for raw in hosts {
      let host = raw.trimmingCharacters(in: .whitespaces).lowercased()
      if host.hasPrefix("*.") {
        suffixes.append(String(host.dropFirst(1)))  // ".openai.com"
      } else if !host.isEmpty {
        exact.insert(host)
      }
    }
    self.exact = exact
    self.suffixes = suffixes
  }

  func allows(_ url: URL?) -> Bool {
    guard let url else { return false }
    if url.absoluteString == "about:blank" { return true }
    guard url.scheme?.lowercased() == "https", let host = url.host?.lowercased() else {
      return false
    }
    if exact.contains(host) { return true }
    return suffixes.contains { host.hasSuffix($0) && host.count > $0.count }
  }
}
