import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static var deepLinkChannel: FlutterMethodChannel?
  private static var pendingInitialLink: String?
  private static var isFlutterReady = false

  static func handleIncomingUrl(_ url: URL) -> Bool {
    guard url.scheme?.lowercased() == "subtrack" else {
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

  private static func attachDeepLinkChannel(messenger: FlutterBinaryMessenger) {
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
        DispatchQueue.main.async {
          UIApplication.shared.open(url, options: [:]) { opened in
            result(opened)
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    deepLinkChannel = channel
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let url = launchOptions?[.url] as? URL {
      _ = Self.handleIncomingUrl(url)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if Self.handleIncomingUrl(url) {
      return true
    }
    return super.application(app, open: url, options: options)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    Self.attachDeepLinkChannel(messenger: engineBridge.applicationRegistrar.messenger())
  }
}
