import Foundation
import WebKit

#if os(iOS)
  import Flutter
  import UIKit
  typealias PlatformView = UIView
#elseif os(macOS)
  import FlutterMacOS
  import Cocoa
  typealias PlatformView = NSView
#endif

/// Visible login web view for one account (§7): uses the account's own
/// data store, blocks main-frame navigations outside `allowedHosts`, opens
/// pop-ups (OAuth windows) in place when allowed, and reports main-frame URL
/// changes to Dart through `SessionWebViewEventsApi.onUrlChanged`.
@MainActor
final class LoginWebViewController: NSObject, WKNavigationDelegate, WKUIDelegate {
  let webView: WKWebView
  private let viewId: Int64
  private let storeId: UUID
  private let allowlist: HostAllowlist
  private let events: SessionWebViewEventsApi
  private var urlObservation: NSKeyValueObservation?

  init(viewId: Int64, storeId: UUID, initialURL: URL?, allowedHosts: [String], events: SessionWebViewEventsApi) {
    self.viewId = viewId
    self.storeId = storeId
    self.allowlist = HostAllowlist(allowedHosts)
    self.events = events
    self.webView = WKWebView(frame: .zero, configuration: SessionDataStores.configuration(for: storeId))
    super.init()
    SessionDataStores.retain(storeId)
    webView.navigationDelegate = self
    webView.uiDelegate = self
    urlObservation = webView.observe(\.url, options: [.new]) { [weak self] webView, _ in
      guard let url = webView.url?.absoluteString else { return }
      Task { @MainActor in self?.report(url) }
    }
    if let initialURL, allowlist.allows(initialURL) {
      webView.load(URLRequest(url: initialURL))
    }
  }

  private func report(_ url: String) {
    let events = self.events
    let viewId = self.viewId
    Task { @MainActor in try? await events.onUrlChanged(viewId: viewId, url: url) }
  }

  /// Called when the platform view is disposed.
  func close() {
    urlObservation?.invalidate()
    urlObservation = nil
    webView.stopLoading()
    webView.navigationDelegate = nil
    webView.uiDelegate = nil
    SessionDataStores.release(storeId)
  }

  func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async
    -> WKNavigationActionPolicy
  {
    let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true
    return !isMainFrame || allowlist.allows(navigationAction.request.url) ? .allow : .cancel
  }

  func webView(
    _ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
    for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures
  ) -> WKWebView? {
    if allowlist.allows(navigationAction.request.url) {
      webView.load(navigationAction.request)
    }
    return nil
  }
}

/// Container that owns the controller, so the web view and its data store
/// stay alive exactly as long as the platform view.
final class LoginContainerView: PlatformView {
  private let controller: LoginWebViewController?

  @MainActor
  init(controller: LoginWebViewController?) {
    self.controller = controller
    super.init(frame: .zero)
    if let webView = controller?.webView {
      webView.frame = bounds
      #if os(iOS)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      #elseif os(macOS)
        webView.autoresizingMask = [.width, .height]
      #endif
      addSubview(webView)
    }
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("not supported") }

  /// Flutter drops its last reference when the platform view is disposed.
  deinit {
    let controller = self.controller
    Task { @MainActor in controller?.close() }
  }
}

@MainActor
private func makeController(viewId: Int64, args: Any?, events: SessionWebViewEventsApi)
  -> LoginWebViewController?
{
  guard let params = args as? [String: Any],
    let sessionKey = params["sessionKey"] as? String,
    let storeId = UUID(uuidString: sessionKey)
  else { return nil }
  let initialURL = (params["initialUrl"] as? String).flatMap(URL.init(string:))
  let hosts = (params["allowedHosts"] as? [String]) ?? []
  return LoginWebViewController(
    viewId: viewId, storeId: storeId, initialURL: initialURL, allowedHosts: hosts, events: events)
}

#if os(iOS)
  final class LoginViewFactory: NSObject, FlutterPlatformViewFactory {
    private let events: SessionWebViewEventsApi

    init(events: SessionWebViewEventsApi) { self.events = events }

    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
      -> FlutterPlatformView
    {
      MainActor.assumeIsolated {
        LoginPlatformView(
          container: LoginContainerView(controller: makeController(viewId: viewId, args: args, events: events)))
      }
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
      FlutterStandardMessageCodec.sharedInstance()
    }
  }

  final class LoginPlatformView: NSObject, FlutterPlatformView {
    private let container: LoginContainerView

    init(container: LoginContainerView) { self.container = container }

    func view() -> UIView { container }
  }
#elseif os(macOS)
  final class LoginViewFactory: NSObject, FlutterPlatformViewFactory {
    private let events: SessionWebViewEventsApi

    init(events: SessionWebViewEventsApi) { self.events = events }

    func create(withViewIdentifier viewId: Int64, arguments args: Any?) -> NSView {
      MainActor.assumeIsolated {
        LoginContainerView(controller: makeController(viewId: viewId, args: args, events: events))
      }
    }

    func createArgsCodec() -> (FlutterMessageCodec & NSObjectProtocol)? {
      FlutterStandardMessageCodec.sharedInstance()
    }
  }
#endif
