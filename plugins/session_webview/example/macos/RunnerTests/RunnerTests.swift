import Foundation
import Testing

@testable import session_webview

// The plugin's pure Swift logic (JSONPath, HostAllowlist, StepExtraction) is
// tested without a Flutter host by plugins/session_webview/darwin/pure_tests
// (run.sh). WebKit behaviour is covered by the Dart integration tests in
// integration_test/. This target only keeps a smoke check for Xcode users.

struct RunnerTests {
  @Test func rootExtractionHidesSensitiveKeys() {
    let r = StepExtraction.extract(
      source: ["accessToken": "t", "plan": "Plus"], sensitiveKeys: ["accessToken"],
      paths: ["all": "$"])
    #expect((r.values["all"] as? [String: Any])?["accessToken"] == nil)
  }
}
