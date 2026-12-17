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

    super.awakeFromNib()
    self.title = "SubTrack"
  }
}
