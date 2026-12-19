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

/// Registry of active visible login controllers keyed by platform `viewId`,
/// allowing `SessionWebViewHostApi.fillCredential` to target a live WebView.
@MainActor
final class LoginWebViewRegistry {
  static let shared = LoginWebViewRegistry()
  private var controllers: [Int64: LoginWebViewController] = [:]

  func register(_ controller: LoginWebViewController, for viewId: Int64) {
    controllers[viewId] = controller
  }

  func unregister(_ viewId: Int64, controller: LoginWebViewController) {
    if controllers[viewId] === controller {
      controllers.removeValue(forKey: viewId)
    }
  }

  func controller(for viewId: Int64) -> LoginWebViewController? {
    controllers[viewId]
  }
}

/// Breaks the strong reference cycle between `WKUserContentController` and
/// `LoginWebViewController`.
private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
  weak var target: WKScriptMessageHandler?

  init(_ target: WKScriptMessageHandler) {
    self.target = target
  }

  func userContentController(
    _ userContentController: WKUserContentController,
    didReceive message: WKScriptMessage
  ) {
    target?.userContentController(userContentController, didReceive: message)
  }
}

/// Guarantees a WebKit `WKUIDelegate` completion handler is invoked exactly
/// once across all branches, including cancellation or deallocation.
private final class OnceCompletion<T> {
  private var handler: ((T) -> Void)?
  private let fallback: T

  init(fallback: T, handler: @escaping (T) -> Void) {
    self.fallback = fallback
    self.handler = handler
  }

  func complete(_ value: T) {
    guard let h = handler else { return }
    handler = nil
    h(value)
  }

  deinit {
    guard let h = handler else { return }
    handler = nil
    let value = fallback
    if Thread.isMainThread {
      h(value)
    } else {
      DispatchQueue.main.async { h(value) }
    }
  }
}

private let authBridgeHandlerName = "subtrackAuth"

/// Main-frame-only login form detector & credential submit observer.
///
/// Strictly read-only observation + submit capture; never auto-clicks buttons,
/// never interacts with CAPTCHAs, never logs credentials, and never writes
/// credentials to Web Storage or globals.
private let loginBridgeUserScript = """
(() => {
  if (window !== window.top) return;
  const handler = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.\(authBridgeHandlerName);
  if (!handler) return;

  function isVisible(el) {
    if (!el || el.disabled || el.readOnly) return false;
    const type = (el.getAttribute('type') || '').toLowerCase();
    if (type === 'hidden') return false;
    const style = window.getComputedStyle(el);
    if (!style || style.display === 'none' || style.visibility === 'hidden') return false;
    const opacity = parseFloat(style.opacity);
    if (!Number.isNaN(opacity) && opacity <= 0.05) return false;
    const rect = el.getBoundingClientRect();
    return rect.width >= 24 && rect.height >= 16;
  }

  function findVisiblePasswordInput(root) {
    const scope = root || document;
    const inputs = scope.querySelectorAll('input[type="password"]');
    for (const el of inputs) {
      if (isVisible(el)) return el;
    }
    return null;
  }

  function isUsernameCandidate(el) {
    if (!isVisible(el)) return false;
    const type = (el.getAttribute('type') || 'text').toLowerCase();
    if (type !== 'email' && type !== 'text' && type !== 'tel' && type !== '') return false;
    if (type === 'search') return false;
    return true;
  }

  function scoreUsernameInput(el) {
    const type = (el.getAttribute('type') || '').toLowerCase();
    const ac = (el.getAttribute('autocomplete') || '').toLowerCase();
    const hint = [
      el.name || '',
      el.id || '',
      el.getAttribute('placeholder') || '',
      el.getAttribute('aria-label') || '',
    ].join(' ').toLowerCase();
    let score = 0;
    if (type === 'email') score += 5;
    if (ac.includes('username') || ac.includes('email')) score += 5;
    if (/email|e-mail|mail|user|login|account|phone|mobile|邮箱|账号|手机号/.test(hint)) score += 3;
    if (el.value && el.value.trim().length > 0) score += 2;
    return score;
  }

  function findUsernameInput(passwordEl) {
    const scope = (passwordEl && passwordEl.form) ? passwordEl.form : document;
    const all = Array.from(scope.querySelectorAll('input')).filter(isUsernameCandidate);
    if (all.length === 0) return null;
    let best = null;
    let bestScore = -1;
    for (const el of all) {
      if (el === passwordEl) continue;
      let score = scoreUsernameInput(el);
      if (passwordEl && (el.compareDocumentPosition(passwordEl) & Node.DOCUMENT_POSITION_FOLLOWING)) {
        score += 1;
      }
      if (score > bestScore) {
        bestScore = score;
        best = el;
      }
    }
    return best;
  }

  let lastUsername = '';
  let lastUsernameOrigin = '';
  let lastFormSignature = '';
  let lastPasswordElement = null;
  let lastSubmitKey = '';
  let lastSubmitAt = 0;
  let detectTimer = null;

  function rememberUsername(el) {
    if (!el || el.tagName !== 'INPUT') return;
    if (!isUsernameCandidate(el)) return;
    const val = (el.value || '').trim();
    if (val.length > 0) {
      lastUsername = val;
      lastUsernameOrigin = window.location.origin;
    }
  }

  function reportFormState() {
    const pwd = findVisiblePasswordInput(document);
    const hasPwd = Boolean(pwd);
    const sig = window.location.href + '|' + hasPwd;
    if (sig === lastFormSignature && pwd === lastPasswordElement) return;
    lastFormSignature = sig;
    lastPasswordElement = pwd;
    try {
      handler.postMessage({
        type: 'loginFormDetected',
        hasPasswordField: hasPwd,
      });
    } catch (_) {}
  }

  function scheduleDetect() {
    if (detectTimer !== null) return;
    detectTimer = window.setTimeout(() => {
      detectTimer = null;
      reportFormState();
    }, 250);
  }

  function quickHash(str) {
    let h = 5381;
    for (let i = 0; i < str.length; i++) {
      h = ((h << 5) + h) ^ str.charCodeAt(i);
    }
    return (h >>> 0).toString(16);
  }

  function emitCredentialIfReady(formOrNull) {
    const pwd = findVisiblePasswordInput(formOrNull || document) || findVisiblePasswordInput(document);
    if (!pwd) return;
    const password = pwd.value || '';
    if (!password) return;
    const userInput = findUsernameInput(pwd);
    let username = userInput ? (userInput.value || '').trim() : '';
    if (!username && lastUsernameOrigin === window.location.origin) {
      username = lastUsername;
    }
    if (!username) return;
    const now = Date.now();
    const dedupKey = username + ':' + password.length + ':' + quickHash(password);
    if (dedupKey === lastSubmitKey && now - lastSubmitAt < 1500) return;
    lastSubmitKey = dedupKey;
    lastSubmitAt = now;
    try {
      handler.postMessage({
        type: 'credentialSubmitted',
        username: username,
        password: password,
      });
    } catch (_) {}
  }

  function isPasswordToggle(el) {
    const text = [
      el.getAttribute('aria-label') || '',
      el.getAttribute('title') || '',
      typeof el.className === 'string' ? el.className : '',
    ].join(' ').toLowerCase();
    return /show|hide|toggle|visibility|reveal|eye|显示|隐藏/.test(text);
  }

  document.addEventListener('input', (e) => rememberUsername(e.target), true);
  document.addEventListener('change', (e) => rememberUsername(e.target), true);

  document.addEventListener('submit', (e) => {
    const form = e.target instanceof HTMLFormElement ? e.target : null;
    emitCredentialIfReady(form);
  }, true);

  document.addEventListener('keydown', (e) => {
    if (e.key !== 'Enter') return;
    const target = e.target;
    if (target instanceof HTMLInputElement && (target.type === 'password' || target.form)) {
      emitCredentialIfReady(target.form);
    }
  }, true);

  document.addEventListener('click', (e) => {
    const target = e.target instanceof Element ? e.target.closest('button, input[type="submit"], [role="button"]') : null;
    if (!target) return;
    if (isPasswordToggle(target)) return;
    const form = target.closest('form');
    emitCredentialIfReady(form);
  }, true);

  function clearEphemeral() {
    lastUsername = '';
    lastUsernameOrigin = '';
    lastSubmitKey = '';
    lastSubmitAt = 0;
  }
  window.addEventListener('pagehide', clearEphemeral);
  window.addEventListener('beforeunload', clearEphemeral);

  if (document.documentElement) {
    const observer = new MutationObserver(() => scheduleDetect());
    observer.observe(document.documentElement, {
      childList: true,
      subtree: true,
      attributes: true,
      attributeFilter: ['style', 'class', 'hidden', 'type', 'disabled'],
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', reportFormState, { once: true });
  } else {
    reportFormState();
  }
  window.addEventListener('load', reportFormState, { once: true });
})();
"""

/// Controlled autofill script run via `callAsyncJavaScript` in the main frame
/// after native Swift origin re-verification. Never clicks submit.
private let fillCredentialJavaScript = """
if (window !== window.top) return false;
const loc = window.location;
if (!loc || loc.protocol !== 'https:' || !loc.hostname) return false;
const portPart = (loc.port && loc.port !== '443') ? (':' + loc.port) : '';
const actualOrigin = 'https://' + loc.hostname.toLowerCase() + portPart;
if (actualOrigin !== expectedOrigin) return false;

function isVisible(el) {
  if (!el || el.disabled || el.readOnly) return false;
  const type = (el.getAttribute('type') || '').toLowerCase();
  if (type === 'hidden') return false;
  const style = window.getComputedStyle(el);
  if (!style || style.display === 'none' || style.visibility === 'hidden') return false;
  const opacity = parseFloat(style.opacity);
  if (!Number.isNaN(opacity) && opacity <= 0.05) return false;
  const rect = el.getBoundingClientRect();
  return rect.width >= 24 && rect.height >= 16;
}

const pwdInputs = Array.from(document.querySelectorAll('input[type="password"]')).filter(isVisible);
if (pwdInputs.length === 0) return false;
const pwdEl = pwdInputs[0];

function isUsernameCandidate(el) {
  if (!isVisible(el) || el === pwdEl) return false;
  const type = (el.getAttribute('type') || 'text').toLowerCase();
  return type === 'email' || type === 'text' || type === 'tel' || type === '';
}

function scoreUsernameInput(el) {
  const type = (el.getAttribute('type') || '').toLowerCase();
  const ac = (el.getAttribute('autocomplete') || '').toLowerCase();
  const hint = [
    el.name || '',
    el.id || '',
    el.getAttribute('placeholder') || '',
    el.getAttribute('aria-label') || '',
  ].join(' ').toLowerCase();
  let score = 0;
  if (type === 'email') score += 5;
  if (ac.includes('username') || ac.includes('email')) score += 5;
  if (/email|e-mail|mail|user|login|account|phone|mobile|邮箱|账号|手机号/.test(hint)) score += 3;
  if (el.compareDocumentPosition(pwdEl) & Node.DOCUMENT_POSITION_FOLLOWING) score += 1;
  return score;
}

const scope = pwdEl.form || document;
const candidates = Array.from(scope.querySelectorAll('input')).filter(isUsernameCandidate);
let userEl = null;
let bestScore = -1;
for (const el of candidates) {
  const score = scoreUsernameInput(el);
  if (score > bestScore) {
    bestScore = score;
    userEl = el;
  }
}

const descriptor = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');
const nativeSetter = descriptor && descriptor.set;

function setNativeValue(el, value) {
  el.focus();
  if (nativeSetter) {
    nativeSetter.call(el, value);
  } else {
    el.value = value;
  }
  el.dispatchEvent(new Event('input', { bubbles: true }));
  el.dispatchEvent(new Event('change', { bubbles: true }));
}

if (userEl && typeof username === 'string' && username.length > 0) {
  setNativeValue(userEl, username);
}
setNativeValue(pwdEl, password);
return true;
"""

/// Native stacked overlay presenting a `window.open` / `target="_blank"` child
/// `WKWebView` that shares the parent's `WKWebViewConfiguration` and
/// `window.opener`.
@MainActor
private final class PopupOverlayView: PlatformView {
  let popupWebView: WKWebView
  private var onClose: (() -> Void)?
  private var titleObservation: NSKeyValueObservation?
  private var urlObservation: NSKeyValueObservation?

  #if os(iOS)
    private let titleLabel = UILabel()
  #elseif os(macOS)
    private let titleLabel = NSTextField(labelWithString: "")
  #endif

  init(popupWebView: WKWebView, onClose: @escaping () -> Void) {
    self.popupWebView = popupWebView
    self.onClose = onClose
    super.init(frame: .zero)
    setupViews()
    observeMetadata()
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("not supported") }

  private func observeMetadata() {
    titleObservation = popupWebView.observe(\.title, options: [.initial, .new]) { [weak self] _, _ in
      Task { @MainActor in self?.refreshTitle() }
    }
    urlObservation = popupWebView.observe(\.url, options: [.initial, .new]) { [weak self] _, _ in
      Task { @MainActor in self?.refreshTitle() }
    }
  }

  private func refreshTitle() {
    let title = popupWebView.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    let host = popupWebView.url?.host ?? ""
    let display = !title.isEmpty ? title : (!host.isEmpty ? host : "安全验证")
    #if os(iOS)
      titleLabel.text = display
    #elseif os(macOS)
      titleLabel.stringValue = display
    #endif
  }

  func tearDown() {
    onClose = nil
    titleObservation?.invalidate()
    titleObservation = nil
    urlObservation?.invalidate()
    urlObservation = nil
    popupWebView.stopLoading()
    popupWebView.navigationDelegate = nil
    popupWebView.uiDelegate = nil
    removeFromSuperview()
  }

  #if os(iOS)
    private func setupViews() {
      backgroundColor = .systemBackground

      let header = UIView()
      header.backgroundColor = .secondarySystemBackground
      header.translatesAutoresizingMaskIntoConstraints = false

      titleLabel.font = .systemFont(ofSize: 14, weight: .semibold)
      titleLabel.textColor = .label
      titleLabel.lineBreakMode = .byTruncatingTail
      titleLabel.translatesAutoresizingMaskIntoConstraints = false

      let closeButton = UIButton(type: .system)
      closeButton.setTitle("关闭", for: .normal)
      closeButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
      closeButton.addTarget(self, action: #selector(handleClose), for: .touchUpInside)
      closeButton.translatesAutoresizingMaskIntoConstraints = false
      closeButton.setContentHuggingPriority(.required, for: .horizontal)
      closeButton.setContentCompressionResistancePriority(.required, for: .horizontal)

      let divider = UIView()
      divider.backgroundColor = .separator
      divider.translatesAutoresizingMaskIntoConstraints = false

      header.addSubview(titleLabel)
      header.addSubview(closeButton)
      header.addSubview(divider)

      popupWebView.translatesAutoresizingMaskIntoConstraints = false
      addSubview(header)
      addSubview(popupWebView)

      NSLayoutConstraint.activate([
        header.topAnchor.constraint(equalTo: topAnchor),
        header.leadingAnchor.constraint(equalTo: leadingAnchor),
        header.trailingAnchor.constraint(equalTo: trailingAnchor),
        header.heightAnchor.constraint(equalToConstant: 44),

        titleLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 14),
        titleLabel.centerYAnchor.constraint(equalTo: header.centerYAnchor),
        titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: closeButton.leadingAnchor, constant: -10),

        closeButton.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -14),
        closeButton.centerYAnchor.constraint(equalTo: header.centerYAnchor),

        divider.leadingAnchor.constraint(equalTo: header.leadingAnchor),
        divider.trailingAnchor.constraint(equalTo: header.trailingAnchor),
        divider.bottomAnchor.constraint(equalTo: header.bottomAnchor),
        divider.heightAnchor.constraint(equalToConstant: 0.5),

        popupWebView.topAnchor.constraint(equalTo: header.bottomAnchor),
        popupWebView.leadingAnchor.constraint(equalTo: leadingAnchor),
        popupWebView.trailingAnchor.constraint(equalTo: trailingAnchor),
        popupWebView.bottomAnchor.constraint(equalTo: bottomAnchor),
      ])
    }

    @objc private func handleClose() {
      onClose?()
    }
  #elseif os(macOS)
    private func setupViews() {
      wantsLayer = true
      layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

      let header = NSView()
      header.wantsLayer = true
      header.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
      header.translatesAutoresizingMaskIntoConstraints = false

      titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
      titleLabel.textColor = .labelColor
      titleLabel.lineBreakMode = .byTruncatingTail
      titleLabel.translatesAutoresizingMaskIntoConstraints = false

      let closeButton = NSButton(title: "关闭", target: self, action: #selector(handleClose))
      closeButton.bezelStyle = .rounded
      closeButton.controlSize = .small
      closeButton.translatesAutoresizingMaskIntoConstraints = false
      closeButton.setContentHuggingPriority(.required, for: .horizontal)
      closeButton.setContentCompressionResistancePriority(.required, for: .horizontal)

      let divider = NSBox()
      divider.boxType = .separator
      divider.translatesAutoresizingMaskIntoConstraints = false

      header.addSubview(titleLabel)
      header.addSubview(closeButton)
      header.addSubview(divider)

      popupWebView.translatesAutoresizingMaskIntoConstraints = false
      addSubview(header)
      addSubview(popupWebView)

      NSLayoutConstraint.activate([
        header.topAnchor.constraint(equalTo: topAnchor),
        header.leadingAnchor.constraint(equalTo: leadingAnchor),
        header.trailingAnchor.constraint(equalTo: trailingAnchor),
        header.heightAnchor.constraint(equalToConstant: 40),

        titleLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 12),
        titleLabel.centerYAnchor.constraint(equalTo: header.centerYAnchor),
        titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: closeButton.leadingAnchor, constant: -10),

        closeButton.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -12),
        closeButton.centerYAnchor.constraint(equalTo: header.centerYAnchor),

        divider.leadingAnchor.constraint(equalTo: header.leadingAnchor),
        divider.trailingAnchor.constraint(equalTo: header.trailingAnchor),
        divider.bottomAnchor.constraint(equalTo: header.bottomAnchor),

        popupWebView.topAnchor.constraint(equalTo: header.bottomAnchor),
        popupWebView.leadingAnchor.constraint(equalTo: leadingAnchor),
        popupWebView.trailingAnchor.constraint(equalTo: trailingAnchor),
        popupWebView.bottomAnchor.constraint(equalTo: bottomAnchor),
      ])
    }

    @objc private func handleClose() {
      onClose?()
    }
  #endif
}

/// Visible login web view for one account (§7): uses the account's own
/// data store, blocks main-frame navigations outside `allowedHosts`, explicitly
/// blocks restricted third-party OAuth providers with Dart notification,
/// supports stacked child pop-up windows sharing `configuration`, implements
/// native JS dialogs, and bridges main-frame credential detection/autofill.
@MainActor
final class LoginWebViewController: NSObject, WKNavigationDelegate, WKUIDelegate,
  WKScriptMessageHandler
{
  let webView: WKWebView
  private let viewId: Int64
  private let storeId: UUID
  private let allowlist: HostAllowlist
  private let events: SessionWebViewEventsApi
  private var urlObservation: NSKeyValueObservation?
  private var popups: [PopupOverlayView] = []
  private var isClosed = false
  private var initialURL: URL?
  private var deadlines: [ObjectIdentifier: Task<Void, Never>] = [:]
  weak var containerView: LoginContainerView?

  var activeWebView: WKWebView {
    popups.last?.popupWebView ?? webView
  }

  init(
    viewId: Int64,
    storeId: UUID,
    initialURL: URL?,
    allowedHosts: [String],
    events: SessionWebViewEventsApi
  ) {
    self.viewId = viewId
    self.storeId = storeId
    self.allowlist = HostAllowlist(allowedHosts)
    self.initialURL = initialURL
    self.events = events

    let config = SessionDataStores.configuration(for: storeId)
    config.userContentController.addUserScript(
      WKUserScript(
        source: loginBridgeUserScript,
        injectionTime: .atDocumentEnd,
        forMainFrameOnly: true
      )
    )
    self.webView = WKWebView(frame: .zero, configuration: config)
    super.init()

    config.userContentController.add(WeakScriptMessageHandler(self), name: authBridgeHandlerName)
    SessionDataStores.retain(storeId)
    LoginWebViewRegistry.shared.register(self, for: viewId)

    webView.navigationDelegate = self
    webView.uiDelegate = self
    urlObservation = webView.observe(\.url, options: [.new]) { [weak self] webView, _ in
      guard let url = CanonicalOrigin.from(url: webView.url) else { return }
      Task { @MainActor in self?.reportUrl(url) }
    }
  }

  // Flutter has now installed the event handlers for this viewId.
  func start() {
    guard !isClosed else { return }
    defer { initialURL = nil }
    if let initialURL {
      switch LoginNavigationPolicy.decide(
        url: initialURL,
        hasTargetFrame: true,
        targetIsMainFrame: true,
        allowlist: allowlist
      ) {
      case .allow:
        webView.load(URLRequest(url: initialURL))
      case .blockThirdParty(let host):
        reportBlockedThirdPartyAuth(host)
      case .cancel:
        reportStatus("blocked")
      }
    } else {
      reportStatus("failed")
    }
  }

  private func reportStatus(_ status: String) {
    guard !isClosed else { return }
    Task { @MainActor [weak self] in
      guard let self, !self.isClosed else { return }
      try? await self.events.onNavigationStatus(viewId: self.viewId, status: status)
    }
  }

  private func cancelDeadline(_ page: WKWebView) {
    deadlines.removeValue(forKey: ObjectIdentifier(page))?.cancel()
  }

  // window.open() can start with an empty document and navigate later.
  // Do not let its didFinish cancel the blank-window deadline.
  private func watch(_ page: WKWebView, blank: Bool) {
    cancelDeadline(page)
    deadlines[ObjectIdentifier(page)] = Task { @MainActor [weak self, weak page] in
      do { try await Task.sleep(nanoseconds: blank ? 6_000_000_000 : 25_000_000_000) }
      catch { return }
      guard let self, let page, !self.isClosed, !Task.isCancelled else { return }
      self.failed(page, reason: blank ? "blank" : "timeout")
      page.stopLoading()
    }
  }

  private func failed(_ page: WKWebView, reason: String) {
    cancelDeadline(page)
    if page !== webView { closePopup(for: page) }
    reportStatus(reason)
  }

  private func reportUrl(_ url: String) {
    guard !isClosed else { return }
    let events = self.events
    let viewId = self.viewId
    Task { @MainActor in try? await events.onUrlChanged(viewId: viewId, url: url) }
  }

  private func reportBlockedThirdPartyAuth(_ providerHost: String) {
    guard !isClosed else { return }
    let events = self.events
    let viewId = self.viewId
    Task { @MainActor in
      try? await events.onBlockedThirdPartyAuth(viewId: viewId, providerHost: providerHost)
    }
  }

  private func reportLoginFormDetected(origin: String, hasPasswordField: Bool) {
    guard !isClosed else { return }
    let events = self.events
    let viewId = self.viewId
    Task { @MainActor in
      try? await events.onLoginFormDetected(
        viewId: viewId,
        origin: origin,
        hasPasswordField: hasPasswordField
      )
    }
  }

  private func reportCredentialSubmitted(origin: String, username: String, password: String) {
    guard !isClosed else { return }
    let events = self.events
    let viewId = self.viewId
    Task { @MainActor in
      try? await events.onCredentialSubmitted(
        viewId: viewId,
        origin: origin,
        username: username,
        password: password
      )
    }
  }

  /// Controlled autofill: re-verifies live main-frame authoritative origin
  /// before executing JS inside the main frame. Never clicks submit and never
  /// logs [password].
  func fillCredential(expectedOrigin: String, username: String, password: String) async -> Bool {
    guard !isClosed else { return false }
    guard let normalizedExpected = CanonicalOrigin.from(url: URL(string: expectedOrigin)) else {
      return false
    }
    let currentOrigin = CanonicalOrigin.from(url: webView.url)
    guard CanonicalOrigin.matches(currentOrigin, expected: normalizedExpected) else {
      return false
    }
    do {
      let raw: Any? = try await webView.callAsyncJavaScript(
        fillCredentialJavaScript,
        arguments: [
          "expectedOrigin": normalizedExpected,
          "username": username,
          "password": password,
        ],
        in: nil,
        contentWorld: .page
      )
      return (raw as? Bool) ?? false
    } catch {
      return false
    }
  }

  /// Called when the platform view is disposed.
  func close() {
    guard !isClosed else { return }
    isClosed = true
    LoginWebViewRegistry.shared.unregister(viewId, controller: self)
    for deadline in deadlines.values { deadline.cancel() }
    deadlines.removeAll()
    closeAllPopups()
    urlObservation?.invalidate()
    urlObservation = nil
    webView.configuration.userContentController.removeScriptMessageHandler(
      forName: authBridgeHandlerName
    )
    webView.stopLoading()
    webView.navigationDelegate = nil
    webView.uiDelegate = nil
    SessionDataStores.release(storeId)
  }

  private func closePopup(_ overlay: PopupOverlayView) {
    guard let idx = popups.firstIndex(where: { $0 === overlay }) else { return }
    cancelDeadline(overlay.popupWebView)
    popups.remove(at: idx)
    overlay.tearDown()
    containerView?.focusActiveWebView()
  }

  private func closePopup(for targetWebView: WKWebView) {
    guard let overlay = popups.first(where: { $0.popupWebView === targetWebView }) else { return }
    closePopup(overlay)
  }

  private func closeAllPopups() {
    let existing = popups
    popups.removeAll()
    for overlay in existing {
      overlay.tearDown()
    }
  }

  // MARK: WKScriptMessageHandler

  func userContentController(
    _ userContentController: WKUserContentController,
    didReceive message: WKScriptMessage
  ) {
    guard !isClosed, message.name == authBridgeHandlerName else { return }
    guard message.webView === self.webView else { return }
    let frameInfo = message.frameInfo
    let secOrigin = frameInfo.securityOrigin
    guard let event = LoginScriptMessageValidator.parse(
      isMainFrame: frameInfo.isMainFrame,
      scheme: secOrigin.protocol,
      host: secOrigin.host,
      port: secOrigin.port,
      body: message.body
    ) else {
      return
    }
    switch event {
    case .formDetected(let origin, let hasPasswordField):
      reportLoginFormDetected(origin: origin, hasPasswordField: hasPasswordField)
    case .credentialSubmitted(let origin, let username, let password):
      reportCredentialSubmitted(origin: origin, username: username, password: password)
    }
  }

  // MARK: WKNavigationDelegate

  func webView(_ page: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
    let blank = page !== webView && (page.url == nil || page.url?.scheme == "about")
    watch(page, blank: blank)
    reportStatus("loading")
  }

  func webView(_ page: WKWebView, didCommit navigation: WKNavigation!) {
    if page.url?.scheme == "https" { watch(page, blank: false) }
  }

  func webView(_ page: WKWebView, didFinish navigation: WKNavigation!) {
    guard page.url?.scheme == "https" else { return }
    cancelDeadline(page)
    reportStatus("loaded")
  }

  func webView(_ page: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
    withError error: Error) {
    handleFailure(page, error: error)
  }

  func webView(_ page: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    handleFailure(page, error: error)
  }

  private func handleFailure(_ page: WKWebView, error: Error) {
    let ns = error as NSError
    // A superseded load and a policy decision already have their own outcome.
    if (ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCancelled)
      || (ns.domain == "WebKitErrorDomain" && ns.code == 102) { return }
    failed(page, reason: "failed")
  }

  func webViewWebContentProcessDidTerminate(_ page: WKWebView) {
    failed(page, reason: "failed")
  }

  func webView(_ page: WKWebView, decidePolicyFor response: WKNavigationResponse) async
    -> WKNavigationResponsePolicy
  {
    if response.isForMainFrame,
       let http = response.response as? HTTPURLResponse, http.statusCode >= 400 {
      reportStatus("failed")
    }
    return .allow
  }

  func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async
    -> WKNavigationActionPolicy
  {
    let hasTargetFrame = navigationAction.targetFrame != nil
    let targetIsMainFrame = navigationAction.targetFrame?.isMainFrame ?? false
    let decision = LoginNavigationPolicy.decide(
      url: navigationAction.request.url,
      hasTargetFrame: hasTargetFrame,
      targetIsMainFrame: targetIsMainFrame,
      allowlist: allowlist
    )
    switch decision {
    case .allow:
      return .allow
    case .cancel:
      if hasTargetFrame { failed(webView, reason: "blocked") }
      else { reportStatus("blocked") }
      return .cancel
    case .blockThirdParty(let providerHost):
      if hasTargetFrame { cancelDeadline(webView) }
      reportBlockedThirdPartyAuth(providerHost)
      if webView !== self.webView {
        closePopup(for: webView)
      }
      return .cancel
    }
  }

  // MARK: WKUIDelegate (Pop-ups)

  func webView(
    _ webView: WKWebView,
    createWebViewWith configuration: WKWebViewConfiguration,
    for navigationAction: WKNavigationAction,
    windowFeatures: WKWindowFeatures
  ) -> WKWebView? {
    let decision = LoginNavigationPolicy.decide(
      url: navigationAction.request.url,
      hasTargetFrame: false,
      targetIsMainFrame: false,
      allowlist: allowlist
    )
    switch decision {
    case .blockThirdParty(let providerHost):
      reportBlockedThirdPartyAuth(providerHost)
      return nil
    case .cancel:
      reportStatus("blocked")
      return nil
    case .allow:
      break
    }

    guard let container = containerView else { reportStatus("failed"); return nil }
    // Initialize with the exact WebKit-supplied `configuration` to preserve
    // `window.opener` and the shared account `WKWebsiteDataStore`.
    let popup = WKWebView(frame: .zero, configuration: configuration)
    popup.navigationDelegate = self
    popup.uiDelegate = self

    let overlay = PopupOverlayView(popupWebView: popup) { [weak self, weak popup] in
      if let popup {
        self?.closePopup(for: popup)
      }
    }
    watch(popup, blank: true)
    popups.append(overlay)
    container.presentPopupOverlay(overlay)
    return popup
  }

  func webViewDidClose(_ webView: WKWebView) {
    closePopup(for: webView)
  }

  // MARK: WKUIDelegate (JS Dialogs)

  private func dialogTitle(for frame: WKFrameInfo) -> String {
    let host = frame.securityOrigin.host.trimmingCharacters(in: .whitespacesAndNewlines)
    return host.isEmpty ? "网页提示" : host
  }

  #if os(iOS)
    private func topViewController(for webView: WKWebView) -> UIViewController? {
      guard var vc = webView.window?.rootViewController else { return nil }
      while let presented = vc.presentedViewController {
        vc = presented
      }
      return vc
    }

    func webView(
      _ webView: WKWebView,
      runJavaScriptAlertPanelWithMessage message: String,
      initiatedByFrame frame: WKFrameInfo,
      completionHandler: @escaping () -> Void
    ) {
      let once = OnceCompletion(fallback: (), handler: completionHandler)
      guard !isClosed, let presenter = topViewController(for: webView) else {
        once.complete(())
        return
      }
      let alert = UIAlertController(
        title: dialogTitle(for: frame),
        message: message,
        preferredStyle: .alert
      )
      alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in once.complete(()) })
      presenter.present(alert, animated: true)
    }

    func webView(
      _ webView: WKWebView,
      runJavaScriptConfirmPanelWithMessage message: String,
      initiatedByFrame frame: WKFrameInfo,
      completionHandler: @escaping (Bool) -> Void
    ) {
      let once = OnceCompletion(fallback: false, handler: completionHandler)
      guard !isClosed, let presenter = topViewController(for: webView) else {
        once.complete(false)
        return
      }
      let alert = UIAlertController(
        title: dialogTitle(for: frame),
        message: message,
        preferredStyle: .alert
      )
      alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in once.complete(false) })
      alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in once.complete(true) })
      presenter.present(alert, animated: true)
    }

    func webView(
      _ webView: WKWebView,
      runJavaScriptTextInputPanelWithPrompt prompt: String,
      defaultText: String?,
      initiatedByFrame frame: WKFrameInfo,
      completionHandler: @escaping (String?) -> Void
    ) {
      let once = OnceCompletion<String?>(fallback: nil, handler: completionHandler)
      guard !isClosed, let presenter = topViewController(for: webView) else {
        once.complete(nil)
        return
      }
      let alert = UIAlertController(
        title: dialogTitle(for: frame),
        message: prompt,
        preferredStyle: .alert
      )
      alert.addTextField { field in
        field.text = defaultText
      }
      alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in once.complete(nil) })
      alert.addAction(UIAlertAction(title: "确定", style: .default) { [weak alert] _ in
        once.complete(alert?.textFields?.first?.text ?? "")
      })
      presenter.present(alert, animated: true)
    }
  #elseif os(macOS)
    func webView(
      _ webView: WKWebView,
      runJavaScriptAlertPanelWithMessage message: String,
      initiatedByFrame frame: WKFrameInfo,
      completionHandler: @escaping () -> Void
    ) {
      let once = OnceCompletion(fallback: (), handler: completionHandler)
      guard !isClosed, let window = webView.window else {
        once.complete(())
        return
      }
      let alert = NSAlert()
      alert.messageText = dialogTitle(for: frame)
      alert.informativeText = message
      alert.addButton(withTitle: "确定")
      alert.beginSheetModal(for: window) { _ in
        once.complete(())
      }
    }

    func webView(
      _ webView: WKWebView,
      runJavaScriptConfirmPanelWithMessage message: String,
      initiatedByFrame frame: WKFrameInfo,
      completionHandler: @escaping (Bool) -> Void
    ) {
      let once = OnceCompletion(fallback: false, handler: completionHandler)
      guard !isClosed, let window = webView.window else {
        once.complete(false)
        return
      }
      let alert = NSAlert()
      alert.messageText = dialogTitle(for: frame)
      alert.informativeText = message
      alert.addButton(withTitle: "确定")
      alert.addButton(withTitle: "取消")
      alert.beginSheetModal(for: window) { response in
        once.complete(response == .alertFirstButtonReturn)
      }
    }

    func webView(
      _ webView: WKWebView,
      runJavaScriptTextInputPanelWithPrompt prompt: String,
      defaultText: String?,
      initiatedByFrame frame: WKFrameInfo,
      completionHandler: @escaping (String?) -> Void
    ) {
      let once = OnceCompletion<String?>(fallback: nil, handler: completionHandler)
      guard !isClosed, let window = webView.window else {
        once.complete(nil)
        return
      }
      let alert = NSAlert()
      alert.messageText = dialogTitle(for: frame)
      alert.informativeText = prompt
      alert.addButton(withTitle: "确定")
      alert.addButton(withTitle: "取消")
      let input = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
      input.stringValue = defaultText ?? ""
      alert.accessoryView = input
      alert.window.initialFirstResponder = input
      alert.beginSheetModal(for: window) { response in
        once.complete(response == .alertFirstButtonReturn ? input.stringValue : nil)
      }
    }
  #endif
}

/// Container that owns the controller, so the web view and its data store
/// stay alive exactly as long as the platform view.
final class LoginContainerView: PlatformView {
  private let controller: LoginWebViewController?
  #if os(macOS)
    private var mouseDownMonitor: Any?
  #endif

  @MainActor
  init(controller: LoginWebViewController?) {
    self.controller = controller
    super.init(frame: .zero)
    controller?.containerView = self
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

  @MainActor
  fileprivate func presentPopupOverlay(_ overlay: PopupOverlayView) {
    overlay.translatesAutoresizingMaskIntoConstraints = false
    addSubview(overlay)
    NSLayoutConstraint.activate([
      overlay.topAnchor.constraint(equalTo: topAnchor),
      overlay.leadingAnchor.constraint(equalTo: leadingAnchor),
      overlay.trailingAnchor.constraint(equalTo: trailingAnchor),
      overlay.bottomAnchor.constraint(equalTo: bottomAnchor),
    ])
    focusActiveWebView()
  }

  @MainActor
  func focusActiveWebView() {
    #if os(macOS)
      guard let target = controller?.activeWebView, let window else { return }
      if let current = window.firstResponder as? NSView, current.isDescendant(of: target) {
        return
      }
      window.makeFirstResponder(target)
    #endif
  }

  #if os(macOS)
    override var acceptsFirstResponder: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func becomeFirstResponder() -> Bool {
      guard let target = controller?.activeWebView else {
        return super.becomeFirstResponder()
      }
      return window?.makeFirstResponder(target) ?? false
    }

    override func mouseDown(with event: NSEvent) {
      focusActiveWebView()
      super.mouseDown(with: event)
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
      removeMouseMonitor()
      super.viewWillMove(toWindow: newWindow)
    }

    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      guard window != nil else { return }
      installMouseMonitor()
    }

    private func installMouseMonitor() {
      guard mouseDownMonitor == nil else { return }
      mouseDownMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown]) {
        [weak self] event in
        guard let self, let window = self.window, event.window === window else {
          return event
        }
        let pointInSelf = self.convert(event.locationInWindow, from: nil)
        guard self.bounds.contains(pointInSelf) else { return event }
        // Only transfer firstResponder when the click lands inside the active
        // WKWebView (do not steal clicks on the pop-up overlay's Close button).
        if let parent = self.superview,
          let hit = self.hitTest(parent.convert(event.locationInWindow, from: nil)),
          let active = self.controller?.activeWebView,
          hit.isDescendant(of: active)
        {
          self.focusActiveWebView()
        }
        return event
      }
    }

    private func removeMouseMonitor() {
      if let monitor = mouseDownMonitor {
        NSEvent.removeMonitor(monitor)
        mouseDownMonitor = nil
      }
    }
  #endif

  /// Flutter drops its last reference when the platform view is disposed.
  deinit {
    #if os(macOS)
      if let monitor = mouseDownMonitor {
        NSEvent.removeMonitor(monitor)
        mouseDownMonitor = nil
      }
    #endif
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
    viewId: viewId,
    storeId: storeId,
    initialURL: initialURL,
    allowedHosts: hosts,
    events: events
  )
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
          container: LoginContainerView(
            controller: makeController(viewId: viewId, args: args, events: events)))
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
        LoginContainerView(
          controller: makeController(viewId: viewId, args: args, events: events))
      }
    }

    func createArgsCodec() -> (FlutterMessageCodec & NSObjectProtocol)? {
      FlutterStandardMessageCodec.sharedInstance()
    }
  }
#endif
