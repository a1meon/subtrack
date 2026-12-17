import Foundation

#if os(iOS)
  import Flutter
  import UIKit
#elseif os(macOS)
  import FlutterMacOS
  import AppKit
#endif

/// Streams system time zone / clock changes to Dart and reports the current
/// IANA time zone.
///
/// Events (`subtrack/system_time_events/changes`), each a map
/// `{"kind": String, "timeZone": String}`:
/// - `timeZone`: `NSSystemTimeZoneDidChange` (user or automatic zone change)
/// - `clock`: `NSSystemClockDidChange` (manual clock change / big NTP jump)
/// - `significant`: iOS `UIApplication.significantTimeChangeNotification`
///   (midnight, carrier time update, DST change)
/// - `dayChanged`: `NSCalendarDayChanged`
/// - `wake`: macOS `NSWorkspace.didWakeNotification` (the clock may have
///   jumped while asleep)
///
/// Method `currentTimeZone` (`subtrack/system_time_events`) returns
/// `TimeZone.current.identifier` after resetting the cached system zone.
public class SystemTimeEventsPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private var sink: FlutterEventSink?
  private var observers: [(NotificationCenter, NSObjectProtocol)] = []

  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(iOS)
      let messenger = registrar.messenger()
    #else
      let messenger = registrar.messenger
    #endif
    let instance = SystemTimeEventsPlugin()
    let methods = FlutterMethodChannel(
      name: "subtrack/system_time_events", binaryMessenger: messenger)
    registrar.addMethodCallDelegate(instance, channel: methods)
    let events = FlutterEventChannel(
      name: "subtrack/system_time_events/changes", binaryMessenger: messenger)
    events.setStreamHandler(instance)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "currentTimeZone":
      result(Self.currentIdentifier())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func currentIdentifier() -> String {
    NSTimeZone.resetSystemTimeZone()
    return TimeZone.current.identifier
  }

  public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    sink = events
    let center = NotificationCenter.default
    observe(center, .NSSystemTimeZoneDidChange, "timeZone")
    observe(center, .NSSystemClockDidChange, "clock")
    observe(center, .NSCalendarDayChanged, "dayChanged")
    #if os(iOS)
      observe(center, UIApplication.significantTimeChangeNotification, "significant")
    #elseif os(macOS)
      observe(NSWorkspace.shared.notificationCenter, NSWorkspace.didWakeNotification, "wake")
    #endif
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    for (center, token) in observers {
      center.removeObserver(token)
    }
    observers.removeAll()
    sink = nil
    return nil
  }

  private func observe(_ center: NotificationCenter, _ name: Notification.Name, _ kind: String) {
    // Delivered on the main queue: event sinks must be called on the
    // platform thread.
    let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
      self?.sink?(["kind": kind, "timeZone": Self.currentIdentifier()])
    }
    observers.append((center, token))
  }
}
