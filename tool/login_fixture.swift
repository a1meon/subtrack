// Compiled only in a disposable smoke-test copy, in LoginWebView.swift.
// The initial document is local HTML. All destinations are denied by policy.
extension LoginWebViewController {
  @MainActor
  func runOfflineFixture() async {
    guard webView.url?.host == "offline.invalid" else { return }
    func check(_ name: String, _ value: Bool) {
      NSLog("OFFLINE_CHECK %@ %@", name, value ? "pass" : "FAIL")
    }
    func script(_ source: String) async -> Bool {
      (try? await webView.evaluateJavaScript(source)) as? Bool == true
    }
    func press(_ index: Int) async {
      let clicked = await script("document.querySelectorAll('button')[\(index)].click();true")
      check("button-\(index)", clicked)
    }
    func pause(_ ms: UInt64) async {
      try? await Task.sleep(nanoseconds: ms * 1_000_000)
    }
    await pause(900)
    let point = CGPoint(x: webView.bounds.midX, y: webView.bounds.midY)
    #if os(macOS)
      if let root = webView.window?.contentView {
        let local = root.convert(point, from: webView)
        let hit = root.hitTest(root.convert(local, to: root.superview))
        check("window-hit", hit?.isDescendant(of: webView) == true)
        NSLog("OFFLINE_CHECK hit-type %@", String(describing: type(of: hit ?? root)))
      }
    #else
      if let window = webView.window {
        let hit = window.hitTest(webView.convert(point, to: window), with: nil)
        check("window-hit", hit?.isDescendant(of: webView) == true)
      }
    #endif
    await press(0)
    check("DOM-focus", await script("document.activeElement === document.querySelector('button')"))
    _ = await script("window.scrollTo(0,100);true")
    await pause(280)
    check("scroll", await script("window.scrollY > 20"))
    _ = await script("window.scrollTo(0,0);true")
    await press(2)
    await pause(500)
    check("apple-denied", popups.isEmpty)
    await press(3)
    await pause(300)
    check("blank-child-created", !popups.isEmpty)
    await pause(1200)
    check("delayed-redirect-denied", popups.isEmpty)
    await press(5)
    await pause(500)
    await press(4)
    await pause(7000)
    check("blank-expired", popups.isEmpty)
    await press(1)
    await pause(500)
    check("main-stays-local", webView.url?.host == "offline.invalid")
  }
}
