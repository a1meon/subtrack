// Shared iOS/macOS implementation of session_webview.
// Design: docs/architecture.md §7 — one persistent WKWebsiteDataStore per
// account, created with WKWebsiteDataStore(forIdentifier: UUID) (iOS 17+ /
// macOS 14+).

#if os(iOS)
  import Flutter
  import UIKit
#elseif os(macOS)
  import FlutterMacOS
  import Cocoa
#endif

/// Platform view type registered for the visible login web view.
let sessionWebViewViewType = "app.subtrack/session_webview"

public class SessionWebviewPlugin: NSObject, FlutterPlugin, SessionWebViewHostApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(iOS)
      let messenger = registrar.messenger()
    #elseif os(macOS)
      let messenger = registrar.messenger
    #endif

    let instance = SessionWebviewPlugin()
    SessionWebViewHostApiSetup.setUp(binaryMessenger: messenger, api: instance)

    // TODO(B5): register a FlutterPlatformViewFactory for
    // `sessionWebViewViewType` that creates a WKWebView whose configuration
    // uses WKWebsiteDataStore(forIdentifier: UUID(uuidString: sessionKey)),
    // blocks navigations to hosts outside `allowedHosts`, and reports URL
    // changes through SessionWebViewEventsApi.onUrlChanged.
  }

  func runSteps(sessionKey: String, stepsJson: String, allowedHosts: [String]) async throws -> String {
    // TODO(B5): run the declarative steps (§3.3) in an off-screen WKWebView
    // bound to the account's data store; enforce allowedHosts including
    // redirects; never log values marked `sensitive`.
    throw PigeonError(code: "unimplemented", message: "runSteps is not implemented yet", details: nil)
  }

  func clear(sessionKey: String) async throws {
    // TODO(B5): WKWebsiteDataStore.remove(forIdentifier: UUID(uuidString: sessionKey)!)
    throw PigeonError(code: "unimplemented", message: "clear is not implemented yet", details: nil)
  }
}
