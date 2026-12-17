/// 32-bit FNV-1a over the UTF-16 code units of [input]; stable across runs
/// and platforms (unlike `String.hashCode`).
int fnv1a32(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash;
}
