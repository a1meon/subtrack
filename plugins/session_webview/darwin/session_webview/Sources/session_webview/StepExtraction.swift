import Foundation

/// Pure extraction rules for the `extract` step (and `fetchJson.extract`
/// argument checks), kept apart from WebKit so they can be unit tested.
enum StepExtraction {
  /// Parses a step's `extract` field. Missing → empty; present but not a
  /// `{name: "$.path"}` object of strings → nil (the caller reports
  /// `invalidSteps` instead of silently ignoring it).
  static func paths(_ value: Any?) -> [String: String]? {
    guard let value else { return [:] }
    guard let dict = value as? [String: Any] else { return nil }
    var paths: [String: String] = [:]
    for (name, path) in dict {
      guard let path = path as? String, JSONPath.parse(path) != nil else { return nil }
      paths[name] = path
    }
    return paths
  }

  /// Applies [paths] to an earlier step's [source] result.
  ///
  /// Sensitive keys of the source are removed before evaluating, so `$`,
  /// wildcards or any path that does not name a sensitive key can never
  /// reach them. A path whose first segment explicitly names a sensitive
  /// key is evaluated against the full source and its result is marked
  /// sensitive too (usable in templates, never returned).
  static func extract(
    source: [String: Any], sensitiveKeys: Set<String>, paths: [String: String]
  ) -> (values: [String: Any], sensitive: Set<String>) {
    let visible = source.filter { !sensitiveKeys.contains($0.key) }
    var values: [String: Any] = [:]
    var sensitive = Set<String>()
    for (name, path) in paths {
      if let first = JSONPath.parse(path)?.first, case .key(let key) = first,
        sensitiveKeys.contains(key)
      {
        values[name] = JSONPath.evaluate(path, in: source) ?? NSNull()
        sensitive.insert(name)
      } else {
        values[name] = JSONPath.evaluate(path, in: visible) ?? NSNull()
      }
    }
    return (values, sensitive)
  }
}
