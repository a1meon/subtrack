import Foundation
import WebKit

/// Runs declarative reader steps (docs/architecture.md §3.3) in an
/// off-screen WKWebView bound to one account's data store.
///
/// Step JSON (an array, executed in order; every step has `id` and `type`):
///
/// | type | fields | result object |
/// |---|---|---|
/// | `navigate` | `url`, optional `waitFor: {selector? , urlMatches?}` | `{url, status?}` |
/// | `fetchJson` | `url`, `method` (GET/POST), `headers`, `body`, `extract: {name: "$.json.path"}` | extracted names + `_status`; redirects are not followed (`needsLogin`, details.redirect) |
/// | `domText` | `selector`, optional `regex` (group 1 if present), optional `as` (default `text`) | `{text}` |
/// | `extract` | `from` (step id), `extract: {name: "$.path"}` over that step's result without its sensitive keys; a path naming a sensitive key yields a sensitive value | extracted names |
///
/// Common optional fields: `timeoutMs` (default 20 000) and `sensitive`
/// (names whose values stay native-side: usable in later steps through
/// `{{stepId.name}}` templates in `url`, `headers` and `body`, but never
/// returned to Dart, logged or put in error messages).
///
/// Returns `{stepId: {name: value}}` as JSON. `fetchJson` runs inside the
/// context of the URL's origin (`credentials: 'include'`); when the web
/// view is not on that host yet it gets an empty document with that origin.
///
/// Errors are `PigeonError`s with `details = {stepId, status?}` and codes:
/// `invalidSteps`, `unsupportedStep`, `hostNotAllowed`, `templateError`,
/// `timeout`, `navigationFailed`, `fetchFailed`, `needsLogin` (HTTP 401/403),
/// `httpError`, `notJson`, `scriptFailed`. Messages never contain values.
@MainActor
final class StepRunner: NSObject, WKNavigationDelegate, WKUIDelegate {
  static let defaultTimeout: TimeInterval = 20

  private let storeId: UUID
  private let allowlist: HostAllowlist
  private let webView: WKWebView
  private var results: [String: [String: Any]] = [:]
  private var sensitive: [String: Set<String>] = [:]
  private var navigationError: Error?
  private var blockedURL: URL?
  private var mainFrameStatus: Int?
  private var committed = false
  private var finished = false

  init(storeId: UUID, allowedHosts: [String]) {
    self.storeId = storeId
    self.allowlist = HostAllowlist(allowedHosts)
    self.webView = WKWebView(
      frame: CGRect(x: 0, y: 0, width: 1024, height: 768),
      configuration: SessionDataStores.configuration(for: storeId))
    super.init()
    webView.navigationDelegate = self
    webView.uiDelegate = self
  }

  func run(stepsJson: String) async throws -> String {
    SessionDataStores.retain(storeId)
    defer {
      webView.stopLoading()
      webView.navigationDelegate = nil
      webView.uiDelegate = nil
      SessionDataStores.release(storeId)
    }
    guard let data = stepsJson.data(using: .utf8),
      let steps = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]]
    else {
      throw Self.error("invalidSteps", nil, "steps must be a JSON array of objects")
    }
    for step in steps {
      try await run(step)
    }
    var out: [String: Any] = [:]
    for (stepId, values) in results {
      let hidden = sensitive[stepId] ?? []
      out[stepId] = values.filter { !hidden.contains($0.key) }
    }
    let json = try JSONSerialization.data(withJSONObject: out, options: [.sortedKeys])
    return String(decoding: json, as: UTF8.self)
  }

  // MARK: - Steps

  private func run(_ step: [String: Any]) async throws {
    guard let stepId = step["id"] as? String, !stepId.isEmpty,
      let type = step["type"] as? String
    else {
      throw Self.error("invalidSteps", nil, "every step needs a string id and type")
    }
    if results[stepId] != nil {
      throw Self.error("invalidSteps", stepId, "duplicate step id")
    }
    sensitive[stepId] = Set((step["sensitive"] as? [String]) ?? [])
    let timeout = (step["timeoutMs"] as? NSNumber).map { $0.doubleValue / 1000 } ?? Self.defaultTimeout
    switch type {
    case "navigate":
      results[stepId] = try await navigate(step, stepId, timeout)
    case "fetchJson":
      results[stepId] = try await fetchJson(step, stepId, timeout)
    case "domText":
      results[stepId] = try await domText(step, stepId)
    case "extract":
      results[stepId] = try extract(step, stepId)
    default:
      throw Self.error("unsupportedStep", stepId, "unknown step type \(type)")
    }
  }

  private func navigate(_ step: [String: Any], _ stepId: String, _ timeout: TimeInterval) async throws
    -> [String: Any]
  {
    let url = try resolveURL(step["url"], stepId)
    try await loadAndWait(url, stepId, timeout)
    if let waitFor = step["waitFor"] as? [String: Any] {
      try await wait(for: waitFor, stepId, timeout)
    }
    var result: [String: Any] = ["url": webView.url?.absoluteString ?? NSNull()]
    if let status = mainFrameStatus { result["status"] = status }
    return result
  }

  private func fetchJson(_ step: [String: Any], _ stepId: String, _ timeout: TimeInterval) async throws
    -> [String: Any]
  {
    let url = try resolveURL(step["url"], stepId)
    guard let host = url.host else { throw Self.error("invalidSteps", stepId, "url has no host") }
    if webView.url?.host?.lowercased() != host.lowercased() {
      try await loadOriginShell(host, stepId, timeout)
    }
    let method = ((step["method"] as? String) ?? "GET").uppercased()
    guard method == "GET" || method == "POST" else {
      throw Self.error("invalidSteps", stepId, "method must be GET or POST")
    }
    var headers: [String: String] = [:]
    for (name, value) in (step["headers"] as? [String: Any]) ?? [:] {
      headers[name] = try template("\(value)", stepId)
    }
    let body: Any = try (step["body"] as? String).map { try template($0, stepId) } ?? NSNull()
    let paths = try extractPaths(step, stepId)

    let script = """
      const init = { method, headers, credentials: 'include', redirect: 'manual' };
      if (body !== null) init.body = body;
      const controller = new AbortController();
      const timer = setTimeout(() => controller.abort(), timeoutMs);
      init.signal = controller.signal;
      try {
        const r = await fetch(url, init);
        if (r.type === 'opaqueredirect') return { redirected: true };
        return { status: r.status, url: r.url, body: await r.text() };
      } finally {
        clearTimeout(timer);
      }
      """
    let raw: Any?
    do {
      raw = try await webView.callAsyncJavaScript(
        script,
        arguments: [
          "url": url.absoluteString, "method": method, "headers": headers, "body": body,
          "timeoutMs": timeout * 1000,
        ],
        in: nil,
        contentWorld: .defaultClient)
    } catch {
      throw Self.error("fetchFailed", stepId, "request failed")
    }
    guard let response = raw as? [String: Any] else {
      throw Self.error("fetchFailed", stepId, "no response")
    }
    // Redirects are never followed: the next hop could be outside the
    // allowlist and would receive our (possibly templated) headers. An API
    // redirect almost always means "go and log in"; a rule that really needs
    // the redirect target must request it in its own step.
    if (response["redirected"] as? Bool) == true {
      throw Self.error("needsLogin", stepId, "redirect not followed (add a separate step if intended)", redirect: true)
    }
    guard let status = (response["status"] as? NSNumber)?.intValue else {
      throw Self.error("fetchFailed", stepId, "no response")
    }
    if let finalURL = (response["url"] as? String).flatMap(URL.init(string:)),
      !finalURL.absoluteString.isEmpty, !allowlist.allows(finalURL)
    {
      throw Self.error("hostNotAllowed", stepId, "redirected to a host outside allowedHosts")
    }
    if status == 401 || status == 403 {
      throw Self.error("needsLogin", stepId, "HTTP \(status)", status: status)
    }
    guard (200..<300).contains(status) else {
      throw Self.error("httpError", stepId, "HTTP \(status)", status: status)
    }
    guard let text = response["body"] as? String,
      let json = try? JSONSerialization.jsonObject(with: Data(text.utf8), options: [.fragmentsAllowed])
    else {
      throw Self.error("notJson", stepId, "response is not JSON", status: status)
    }
    var values: [String: Any] = ["_status": status]
    for (name, path) in paths {
      values[name] = JSONPath.evaluate(path, in: json) ?? NSNull()
    }
    return values
  }

  private func domText(_ step: [String: Any], _ stepId: String) async throws -> [String: Any] {
    guard let selector = step["selector"] as? String else {
      throw Self.error("invalidSteps", stepId, "domText needs a selector")
    }
    let name = (step["as"] as? String) ?? "text"
    let raw: Any?
    do {
      raw = try await webView.callAsyncJavaScript(
        "const el = document.querySelector(selector); return el ? el.innerText : null;",
        arguments: ["selector": selector], in: nil, contentWorld: .defaultClient)
    } catch {
      throw Self.error("scriptFailed", stepId, "could not read the page")
    }
    guard var text = raw as? String else { return [name: NSNull()] }
    text = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if let pattern = step["regex"] as? String {
      guard let regex = try? NSRegularExpression(pattern: pattern) else {
        throw Self.error("invalidSteps", stepId, "invalid regex")
      }
      let range = NSRange(text.startIndex..., in: text)
      guard let match = regex.firstMatch(in: text, range: range) else { return [name: NSNull()] }
      let group = match.numberOfRanges > 1 ? 1 : 0
      guard let r = Range(match.range(at: group), in: text) else { return [name: NSNull()] }
      text = String(text[r])
    }
    return [name: text]
  }

  private func extract(_ step: [String: Any], _ stepId: String) throws -> [String: Any] {
    guard let from = step["from"] as? String, let source = results[from] else {
      throw Self.error("invalidSteps", stepId, "extract needs `from` naming an earlier step")
    }
    let paths = try extractPaths(step, stepId)
    let (values, derivedSensitive) = StepExtraction.extract(
      source: source, sensitiveKeys: sensitive[from] ?? [], paths: paths)
    sensitive[stepId, default: []].formUnion(derivedSensitive)
    return values
  }

  private func extractPaths(_ step: [String: Any], _ stepId: String) throws -> [String: String] {
    guard let paths = StepExtraction.paths(step["extract"]) else {
      throw Self.error("invalidSteps", stepId, "extract must map names to JSONPath strings")
    }
    return paths
  }

  // MARK: - Helpers

  private func resolveURL(_ value: Any?, _ stepId: String) throws -> URL {
    guard let raw = value as? String else {
      throw Self.error("invalidSteps", stepId, "url must be a string")
    }
    guard let url = URL(string: try template(raw, stepId)) else {
      throw Self.error("invalidSteps", stepId, "invalid url")
    }
    guard allowlist.allows(url) else {
      throw Self.error("hostNotAllowed", stepId, "url host is outside allowedHosts")
    }
    return url
  }

  private static let templatePattern = try! NSRegularExpression(
    pattern: #"\{\{\s*([A-Za-z0-9_-]+)\.([A-Za-z0-9_-]+)\s*\}\}"#)

  /// Replaces `{{stepId.name}}` with earlier results (sensitive included).
  private func template(_ input: String, _ stepId: String) throws -> String {
    var output = ""
    var last = input.startIndex
    let matches = Self.templatePattern.matches(in: input, range: NSRange(input.startIndex..., in: input))
    for match in matches {
      guard let whole = Range(match.range, in: input),
        let stepRange = Range(match.range(at: 1), in: input),
        let nameRange = Range(match.range(at: 2), in: input)
      else { continue }
      let ref = String(input[stepRange])
      let name = String(input[nameRange])
      guard let value = results[ref]?[name], !(value is NSNull) else {
        throw Self.error("templateError", stepId, "missing value for {{\(ref).\(name)}}")
      }
      output += input[last..<whole.lowerBound]
      output += "\(value)"
      last = whole.upperBound
    }
    output += input[last...]
    return output
  }

  /// Loads [url] and waits until the main frame finished loading, or was
  /// committed and its DOM is ready (slow third-party sub-resources do not
  /// block reading). Dynamic content is awaited with `waitFor`.
  private func loadAndWait(_ url: URL, _ stepId: String, _ timeout: TimeInterval) async throws {
    navigationError = nil
    blockedURL = nil
    mainFrameStatus = nil
    committed = false
    finished = false
    webView.load(URLRequest(url: url))
    let deadline = Date().addingTimeInterval(timeout)
    while true {
      if blockedURL != nil {
        webView.stopLoading()
        throw Self.error("hostNotAllowed", stepId, "navigation to a host outside allowedHosts was blocked")
      }
      if navigationError != nil {
        throw Self.error("navigationFailed", stepId, "page failed to load")
      }
      if finished { return }
      if committed, await domReady() { return }
      if Date() > deadline {
        webView.stopLoading()
        throw Self.error("timeout", stepId, "page did not finish loading")
      }
      try await Task.sleep(nanoseconds: 100_000_000)
    }
  }

  /// Gives the web view an empty document whose origin is `https://host/`
  /// so that `fetch` is same-origin and sends the account's cookies,
  /// without loading the site's (often heavy) web app.
  private func loadOriginShell(_ host: String, _ stepId: String, _ timeout: TimeInterval) async throws {
    guard let base = URL(string: "https://\(host)/") else {
      throw Self.error("invalidSteps", stepId, "invalid host")
    }
    navigationError = nil
    blockedURL = nil
    committed = false
    finished = false
    webView.loadHTMLString("<!doctype html><meta charset=utf-8><title></title>", baseURL: base)
    let deadline = Date().addingTimeInterval(timeout)
    while !finished {
      if navigationError != nil { throw Self.error("navigationFailed", stepId, "page failed to load") }
      if Date() > deadline { throw Self.error("timeout", stepId, "page did not finish loading") }
      try await Task.sleep(nanoseconds: 50_000_000)
    }
  }

  private func domReady() async -> Bool {
    let state = try? await webView.callAsyncJavaScript(
      "return document.readyState;", arguments: [:], in: nil, contentWorld: .defaultClient)
    return (state as? String).map { $0 != "loading" } ?? false
  }

  private func wait(for condition: [String: Any], _ stepId: String, _ timeout: TimeInterval) async throws {
    let selector = condition["selector"] as? String
    let urlRegex = try (condition["urlMatches"] as? String).map {
      do { return try NSRegularExpression(pattern: $0) } catch {
        throw Self.error("invalidSteps", stepId, "invalid urlMatches")
      }
    }
    let deadline = Date().addingTimeInterval(timeout)
    while true {
      var ok = true
      if let urlRegex {
        let current = webView.url?.absoluteString ?? ""
        ok = urlRegex.firstMatch(in: current, range: NSRange(current.startIndex..., in: current)) != nil
      }
      if ok, let selector {
        let found = try? await webView.callAsyncJavaScript(
          "return document.querySelector(selector) !== null;",
          arguments: ["selector": selector], in: nil, contentWorld: .defaultClient)
        ok = (found as? Bool) == true
      }
      if ok { return }
      if blockedURL != nil {
        throw Self.error("hostNotAllowed", stepId, "navigation to a host outside allowedHosts was blocked")
      }
      if Date() > deadline { throw Self.error("timeout", stepId, "waitFor condition not met") }
      try await Task.sleep(nanoseconds: 250_000_000)
    }
  }

  static func error(
    _ code: String, _ stepId: String?, _ message: String, status: Int? = nil, redirect: Bool = false
  ) -> PigeonError {
    var details: [String: Any] = [:]
    if redirect { details["redirect"] = true }
    if let stepId { details["stepId"] = stepId }
    if let status { details["status"] = status }
    return PigeonError(code: code, message: message, details: details)
  }

  // MARK: - WKNavigationDelegate

  func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async
    -> WKNavigationActionPolicy
  {
    // Main-frame navigations (including server redirects) must stay on
    // allowed hosts; sub-frames (captcha widgets etc.) are not restricted.
    let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true
    if isMainFrame && !allowlist.allows(navigationAction.request.url) {
      blockedURL = navigationAction.request.url
      return .cancel
    }
    return .allow
  }

  func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async
    -> WKNavigationResponsePolicy
  {
    if navigationResponse.isForMainFrame, let http = navigationResponse.response as? HTTPURLResponse {
      mainFrameStatus = http.statusCode
    }
    return .allow
  }

  func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
    committed = true
  }

  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    finished = true
  }

  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    recordNavigationError(error)
  }

  func webView(
    _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error
  ) {
    recordNavigationError(error)
  }

  private func recordNavigationError(_ error: Error) {
    let ns = error as NSError
    // Cancelled by us (blocked host) or superseded by a redirect/new load.
    if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCancelled { return }
    if ns.domain == "WebKitErrorDomain" && ns.code == 102 { return }
    navigationError = error
  }

  // MARK: - WKUIDelegate

  /// No pop-up windows off-screen.
  func webView(
    _ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
    for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures
  ) -> WKWebView? {
    nil
  }
}
