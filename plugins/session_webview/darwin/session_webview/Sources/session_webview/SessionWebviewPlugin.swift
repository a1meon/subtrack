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
    KeychainVaultHostApiSetup.setUp(binaryMessenger: messenger, api: KeychainVault())
    let events = SessionWebViewEventsApi(binaryMessenger: messenger)
    registrar.register(LoginViewFactory(events: events), withId: sessionWebViewViewType)
  }

  func startLogin(viewId: Int64) async throws {
    try await MainActor.run {
      guard let controller = LoginWebViewRegistry.shared.controller(for: viewId) else {
        throw PigeonError(code: "viewUnavailable", message: nil, details: nil)
      }
      controller.start()
    }
  }

  func runSteps(sessionKey: String, stepsJson: String, allowedHosts: [String]) async throws -> String {
    try await Self.runOnMain(sessionKey: sessionKey, stepsJson: stepsJson, allowedHosts: allowedHosts)
  }

  func clear(sessionKey: String) async throws {
    try await Self.clearOnMain(sessionKey: sessionKey)
  }

  func fillCredential(
    viewId: Int64,
    expectedOrigin: String,
    username: String,
    password: String
  ) async throws -> Bool {
    await Self.fillOnMain(
      viewId: viewId,
      expectedOrigin: expectedOrigin,
      username: username,
      password: password
    )
  }

  @MainActor
  private static func runOnMain(sessionKey: String, stepsJson: String, allowedHosts: [String]) async throws
    -> String
  {
    let id = try SessionDataStores.identifier(sessionKey)
    let runner = StepRunner(storeId: id, allowedHosts: allowedHosts)
    return try await runner.run(stepsJson: stepsJson)
  }

  @MainActor
  private static func clearOnMain(sessionKey: String) async throws {
    try await SessionDataStores.remove(SessionDataStores.identifier(sessionKey))
  }

  @MainActor
  private static func fillOnMain(
    viewId: Int64,
    expectedOrigin: String,
    username: String,
    password: String
  ) async -> Bool {
    guard let controller = LoginWebViewRegistry.shared.controller(for: viewId) else {
      return false
    }
    return await controller.fillCredential(
      expectedOrigin: expectedOrigin,
      username: username,
      password: password
    )
  }
}
