import Flutter
import Testing
import UIKit

struct RunnerTests {

  @Test func hostLaunches() {
    // Runs inside the Runner.app test host; just proves the host process
    // starts and the test bundle loads into it.
    #expect(Bundle.main.bundleIdentifier == "app.subtrack.subtrack")
  }

}
