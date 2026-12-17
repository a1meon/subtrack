import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    // docs/design/01 §8: default 1180×760, minimum 760×560.
    self.contentMinSize = NSSize(width: 760, height: 560)
    var frame = self.frame
    frame.size = NSSize(width: 1180, height: 760)
    self.setFrame(frame, display: true)
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    // Keep the native title bar aligned with the in-app appearance setting.
    let appearanceChannel = FlutterMethodChannel(
      name: "app.subtrack/window_appearance",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    appearanceChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "setAppearance" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let mode = call.arguments as? String
      switch mode {
      case "dark":
        self?.appearance = NSAppearance(named: .darkAqua)
      case "light":
        self?.appearance = NSAppearance(named: .aqua)
      default:
        self?.appearance = nil
      }
      result(nil)
    }

    super.awakeFromNib()
    self.title = "SubTrack"
  }
}
