import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private static var deepLinkChannel: FlutterMethodChannel?
  private static var pendingInitialLink: String?
  private static var isFlutterReady = false

  static func attachDeepLinkChannel(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "app.subtrack/deep_link",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "getInitialLink":
        isFlutterReady = true
        let link = pendingInitialLink
        pendingInitialLink = nil
        result(link)
      case "openExternalUrl":
        guard
          let raw = call.arguments as? String,
          let url = URL(string: raw),
          let scheme = url.scheme?.lowercased(),
          scheme == "https" || scheme == "http"
        else {
          result(false)
          return
        }
        result(NSWorkspace.shared.open(url))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    deepLinkChannel = channel
  }

  static func handleIncomingUrl(_ url: URL) -> Bool {
    // "subtrack-maclocal" belongs to the separately installed Mac build.
    guard let scheme = url.scheme?.lowercased(),
      scheme == "subtrack" || scheme == "subtrack-maclocal"
    else {
      return false
    }
    let raw = url.absoluteString
    if isFlutterReady, let channel = deepLinkChannel {
      DispatchQueue.main.async {
        channel.invokeMethod("onLink", arguments: raw)
      }
    } else {
      pendingInitialLink = raw
    }
    return true
  }

  override func application(_ application: NSApplication, open urls: [URL]) {
    var handledAny = false
    for url in urls {
      if Self.handleIncomingUrl(url) {
        handledAny = true
      }
    }
    if !handledAny {
      super.application(application, open: urls)
    }
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
