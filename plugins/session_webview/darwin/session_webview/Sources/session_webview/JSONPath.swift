import Foundation

/// Minimal JSONPath for reader rules (§3.3): `$`, `.key`, `['key']`,
/// `[index]`. Returns nil when any segment is missing.
enum JSONPath {
  enum Segment: Equatable { case key(String), index(Int) }

  static func parse(_ path: String) -> [Segment]? {
    var chars = Array(path)
    guard chars.first == "$" else { return nil }
    chars.removeFirst()
    var segments: [Segment] = []
    var i = 0
    while i < chars.count {
      switch chars[i] {
      case ".":
        var j = i + 1
        while j < chars.count, chars[j] != ".", chars[j] != "[" { j += 1 }
        let key = String(chars[(i + 1)..<j])
        if key.isEmpty { return nil }
        segments.append(.key(key))
        i = j
      case "[":
        guard let close = chars[i...].firstIndex(of: "]") else { return nil }
        let inner = String(chars[(i + 1)..<close]).trimmingCharacters(in: .whitespaces)
        if let n = Int(inner) {
          segments.append(.index(n))
        } else if inner.count >= 2,
          let q = inner.first, q == "'" || q == "\"", inner.last == q
        {
          segments.append(.key(String(inner.dropFirst().dropLast())))
        } else {
          return nil
        }
        i = close + 1
      default:
        return nil
      }
    }
    return segments
  }

  /// Value at [path] in [root] (a JSONSerialization object), or nil.
  static func evaluate(_ path: String, in root: Any) -> Any? {
    guard let segments = parse(path) else { return nil }
    var current: Any? = root
    for segment in segments {
      switch segment {
      case .key(let k):
        current = (current as? [String: Any])?[k]
      case .index(let n):
        guard let array = current as? [Any] else { return nil }
        let idx = n < 0 ? array.count + n : n
        current = (0..<array.count).contains(idx) ? array[idx] : nil
      }
      if current == nil { return nil }
    }
    return current
  }
}
