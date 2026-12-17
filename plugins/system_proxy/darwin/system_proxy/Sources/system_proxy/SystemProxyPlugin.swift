import Foundation

#if os(iOS)
  import Flutter
#elseif os(macOS)
  import FlutterMacOS
#endif

/// Exposes Darwin CFNetwork system proxy settings to Dart via MethodChannel
/// `subtrack/system_proxy`.
public class SystemProxyPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(iOS)
      let messenger = registrar.messenger()
    #else
      let messenger = registrar.messenger
    #endif
    let channel = FlutterMethodChannel(
      name: "subtrack/system_proxy",
      binaryMessenger: messenger
    )
    let instance = SystemProxyPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getProxySettings":
      result(SystemProxyCore.currentSnapshot())
    case "getProxiesForUrl":
      guard let urlString = call.arguments as? String else {
        result(
          FlutterError(
            code: "invalid-argument",
            message: "Expected URL string argument",
            details: nil
          )
        )
        return
      }
      result(SystemProxyCore.resolveCurrentProxies(for: urlString))
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
