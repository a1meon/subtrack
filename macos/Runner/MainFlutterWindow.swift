import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    // V2 Dark-by-Default: prevent cold-start white flash on title bar & canvas (#09090B).
    self.appearance = NSAppearance(named: .darkAqua)
    self.backgroundColor = NSColor(
      srgbRed: 9.0 / 255.0,
      green: 9.0 / 255.0,
      blue: 11.0 / 255.0,
      alpha: 1.0
    )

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
        self?.backgroundColor = NSColor(
          srgbRed: 9.0 / 255.0,
          green: 9.0 / 255.0,
          blue: 11.0 / 255.0,
          alpha: 1.0
        )
      case "light":
        self?.appearance = NSAppearance(named: .aqua)
        self?.backgroundColor = NSColor(
          srgbRed: 250.0 / 255.0,
          green: 250.0 / 255.0,
          blue: 250.0 / 255.0,
          alpha: 1.0
        )
      default:
        self?.appearance = nil
        self?.backgroundColor = NSColor.windowBackgroundColor
      }
      result(nil)
    }

    super.awakeFromNib()
    self.title = "SubTrack"
  }
}
