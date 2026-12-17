// Unit tests for the Foundation-only parts of session_webview (JSONPath,
// HostAllowlist, StepExtraction). They need no Flutter or WebKit host:
//   plugins/session_webview/darwin/pure_tests/run.sh
import Foundation

var failures = 0
var checks = 0

func expect(_ condition: @autoclosure () -> Bool, _ label: String, line: Int = #line) {
  checks += 1
  if !condition() {
    failures += 1
    print("FAIL line \(line): \(label)")
  }
}

func leaksToken(_ value: Any?) -> Bool {
  guard let value else { return false }
  guard JSONSerialization.isValidJSONObject(["v": value]),
    let data = try? JSONSerialization.data(withJSONObject: ["v": value])
  else { return "\(value)".contains("secret-token") }
  return String(decoding: data, as: UTF8.self).contains("secret-token")
}

// MARK: StepExtraction

let source: [String: Any] = [
  "_status": 200,
  "accessToken": "secret-token",
  "user": ["name": "Ann"],
]
let sensitiveKeys: Set<String> = ["accessToken"]
func run(_ paths: [String: String]) -> (values: [String: Any], sensitive: Set<String>) {
  StepExtraction.extract(source: source, sensitiveKeys: sensitiveKeys, paths: paths)
}

do {  // `$` returns the source without sensitive keys
  let r = run(["all": "$"])
  let all = r.values["all"] as? [String: Any]
  expect(all != nil, "$ returns an object")
  expect(all?["accessToken"] == nil, "$ drops accessToken")
  expect((all?["_status"] as? Int) == 200, "$ keeps other keys")
  expect(!leaksToken(r.values["all"]), "$ does not leak")
  expect(r.sensitive.isEmpty, "$ result not sensitive")
}

do {  // wildcard spellings cannot reach sensitive keys
  let r = run(["a": "$.*", "b": "$['*']", "c": "$.user"])
  expect(!leaksToken(r.values["a"]), "$.* does not leak")
  expect(!leaksToken(r.values["b"]), "$['*'] does not leak")
  expect(!leaksToken(r.values["c"]), "$.user does not leak")
  expect(r.sensitive.isEmpty, "wildcards not marked sensitive")
}

do {  // explicit references are allowed but marked sensitive
  let r = run(["tok": "$.accessToken", "tok2": "$['accessToken']", "name": "$.user.name"])
  expect((r.values["tok"] as? String) == "secret-token", "explicit path reads the value")
  expect((r.values["tok2"] as? String) == "secret-token", "bracket path reads the value")
  expect(r.sensitive == ["tok", "tok2"], "explicit references are sensitive")
  expect((r.values["name"] as? String) == "Ann", "normal path works")
}

do {  // extract field validation
  expect(StepExtraction.paths(nil) == [:], "missing extract is empty")
  expect(StepExtraction.paths(["a": "$.x"]) == ["a": "$.x"], "valid extract")
  expect(StepExtraction.paths(["a": 1]) == nil, "non-string path rejected")
  expect(StepExtraction.paths(["$.x"]) == nil, "array rejected")
  expect(StepExtraction.paths("$.x") == nil, "string rejected")
  expect(StepExtraction.paths(["a": "x.y"]) == nil, "path without $ rejected")
  expect(StepExtraction.paths(["a": "$..deep"]) == nil, "recursive descent rejected")
}

// MARK: JSONPath

do {
  let root: [String: Any] = ["a": ["b": [10, 20]], "c d": true]
  expect((JSONPath.evaluate("$.a.b[1]", in: root) as? Int) == 20, "index")
  expect((JSONPath.evaluate("$.a.b[-1]", in: root) as? Int) == 20, "negative index")
  expect((JSONPath.evaluate("$['c d']", in: root) as? Bool) == true, "quoted key")
  expect(JSONPath.evaluate("$.a.b[5]", in: root) == nil, "out of range")
  expect(JSONPath.evaluate("$.missing.x", in: root) == nil, "missing key")
}

// MARK: HostAllowlist

do {
  let list = HostAllowlist(["chatgpt.com", "*.openai.com"])
  expect(list.allows(URL(string: "https://chatgpt.com/x")), "exact host")
  expect(list.allows(URL(string: "https://CHATGPT.com/")), "case-insensitive")
  expect(list.allows(URL(string: "https://auth.openai.com/")), "wildcard subdomain")
  expect(!list.allows(URL(string: "https://openai.com/")), "wildcard excludes apex")
  expect(!list.allows(URL(string: "https://evilopenai.com/")), "suffix trick")
  expect(!list.allows(URL(string: "http://chatgpt.com/")), "http refused")
  expect(!list.allows(URL(string: "https://chatgpt.com.evil.io/")), "prefix trick")
  expect(list.allows(URL(string: "about:blank")), "about:blank")
  expect(!list.allows(nil), "nil URL")
}

print("\(checks - failures)/\(checks) checks passed")
exit(failures == 0 ? 0 : 1)
