import Foundation
import WebKit

/// One persistent, isolated `WKWebsiteDataStore` per account (§7).
@MainActor
enum SessionDataStores {
  /// Number of live web views per session key; `clear` refuses while > 0.
  private static var inUse: [UUID: Int] = [:]

  static func identifier(_ sessionKey: String) throws -> UUID {
    guard let uuid = UUID(uuidString: sessionKey) else {
      throw PigeonError(code: "invalidSessionKey", message: "sessionKey must be a UUID", details: nil)
    }
    return uuid
  }

  /// A configuration bound to the account's data store.
  static func configuration(for id: UUID) -> WKWebViewConfiguration {
    let config = WKWebViewConfiguration()
    config.websiteDataStore = WKWebsiteDataStore(forIdentifier: id)
    config.preferences.javaScriptCanOpenWindowsAutomatically = true
    config.defaultWebpagePreferences.allowsContentJavaScript = true
    // Look like Safari; some sites refuse unknown embedded browsers.
    config.applicationNameForUserAgent = "Version/17.0 Safari/605.1.15"
    #if os(iOS)
      config.allowsInlineMediaPlayback = true
    #endif
    return config
  }

  static func retain(_ id: UUID) { inUse[id, default: 0] += 1 }

  static func release(_ id: UUID) {
    let n = (inUse[id] ?? 1) - 1
    inUse[id] = n > 0 ? n : nil
  }

  private static var webKitReady = false

  /// `WKWebsiteDataStore.remove(forIdentifier:)` crashes (EXC_BAD_ACCESS in
  /// `WTF::RunLoop::dispatch`, macOS 26) when nothing has initialised WebKit
  /// in the process yet; creating one web view first avoids it.
  private static func ensureWebKitInitialised() {
    guard !webKitReady else { return }
    _ = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
    webKitReady = true
  }

  /// Separate function so the store reference is released before removal.
  private static func wipe(_ id: UUID) async {
    let store = WKWebsiteDataStore(forIdentifier: id)
    await store.removeData(
      ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast)
    for cookie in await store.httpCookieStore.allCookies() {
      await store.httpCookieStore.deleteCookie(cookie)
    }
  }

  /// Deletes cookies, storage and caches of the account.
  static func remove(_ id: UUID) async throws {
    ensureWebKitInitialised()
    if inUse[id] != nil {
      throw PigeonError(code: "sessionInUse", message: "close the web view before clearing its session", details: nil)
    }
    // remove(forIdentifier:) deletes the files, but a store that was used in
    // this process keeps its session (cookies) in memory and would be handed
    // out again by WKWebsiteDataStore(forIdentifier:). Wipe it explicitly
    // first.
    await wipe(id)
    // WebKit may still hold the store briefly after the last view is gone.
    var lastError: Error?
    for _ in 0..<5 {
      do {
        try await WKWebsiteDataStore.remove(forIdentifier: id)
        return
      } catch {
        lastError = error
        try? await Task.sleep(nanoseconds: 200_000_000)
      }
    }
    throw PigeonError(code: "clearFailed", message: "could not remove the session data store: \(lastError.map { "\($0)" } ?? "unknown")", details: nil)
  }
}
