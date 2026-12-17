// Monogram and colour for user-created platforms (docs/design/03): no brand
// colour, so the colour is picked from the 6-colour chart palette
// (docs/design/01 §2.3) by a stable hash of the name — same name, same
// colour, on every device. Derived locally, never synced (§3.3).

import '../../shared/stable_hash.dart';

const List<(String, String)> _palette = [
  ('#4F46E5', '#8B8CF8'),
  ('#0EA5E9', '#38BDF8'),
  ('#14B8A6', '#2DD4BF'),
  ('#F59E0B', '#FBBF24'),
  ('#EC4899', '#F472B6'),
  ('#8B5CF6', '#A78BFA'),
];

/// (light, dark) monogram background for a custom platform named [name].
(String, String) customPlatformColors(String name) =>
    _palette[fnv1a32(name.trim().toLowerCase()) % _palette.length];

/// First character of [name]; Latin letters upper-cased; `?` when empty.
String customPlatformMonogram(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  return String.fromCharCode(trimmed.runes.first).toUpperCase();
}
