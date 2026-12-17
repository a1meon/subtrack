import Cocoa
import FlutterMacOS
import Testing

struct RunnerTests {

  @Test func hostLaunches() {
    // Runs inside the subtrack.app test host; just proves the host process
    // starts and the test bundle loads into it.
    #expect(Bundle.main.bundleIdentifier == "app.subtrack.subtrack")
  }

}
