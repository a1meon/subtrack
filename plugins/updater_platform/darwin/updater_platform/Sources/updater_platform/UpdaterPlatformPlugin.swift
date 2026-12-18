import Foundation

#if os(iOS)
  import Flutter
  import UIKit
#elseif os(macOS)
  import AppKit
  import FlutterMacOS
#endif

/// Exposes safe Darwin updater actions over MethodChannel
/// `app.subtrack/updater_platform` (docs/architecture.md §11.2).
public class UpdaterPlatformPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(iOS)
      let messenger = registrar.messenger()
    #else
      let messenger = registrar.messenger
    #endif
    let channel = FlutterMethodChannel(
      name: "app.subtrack/updater_platform",
      binaryMessenger: messenger
    )
    let instance = UpdaterPlatformPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getUpdateCacheDir":
      result(UpdaterPlatformCore.primaryUpdateCacheDirectory()?.path)

    case "openInstaller":
      #if os(macOS)
        guard let rawPath = call.arguments as? String else {
          result(false)
          return
        }
        let roots = UpdaterPlatformCore.defaultAllowedInstallerRoots()
        guard let safeURL = UpdaterPlatformCore.validateInstallerPath(
          rawPath,
          allowedRoots: roots
        ) else {
          result(false)
          return
        }
        result(NSWorkspace.shared.open(safeURL))
      #else
        // iOS read-only sandbox: never open or install local binaries.
        result(false)
      #endif

    case "quitForInstall":
      #if os(macOS)
        result(true)
        DispatchQueue.main.async {
          NSApp.terminate(nil)
        }
      #else
        result(false)
      #endif

    case "openExternalUpdatePage":
      guard let rawURL = call.arguments as? String else {
        result(false)
        return
      }
      #if os(macOS)
        guard let safeURL = UpdaterPlatformCore.validateExternalUpdateURL(
          rawURL,
          isMacOS: true
        ) else {
          result(false)
          return
        }
        result(NSWorkspace.shared.open(safeURL))
      #elseif os(iOS)
        guard let safeURL = UpdaterPlatformCore.validateExternalUpdateURL(
          rawURL,
          isMacOS: false
        ) else {
          result(false)
          return
        }
        DispatchQueue.main.async {
          UIApplication.shared.open(safeURL, options: [:]) { opened in
            result(opened)
          }
        }
      #else
        result(false)
      #endif

    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
