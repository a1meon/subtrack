import 'package:json_annotation/json_annotation.dart';

/// Platform category (docs/architecture.md §3.1, §3.2, §16.15).
///
/// Canonical V2 wire/SQL values: `ai_tools`, `video`, `music`, `vpn`, `other`.
/// Legacy local values (`ai` -> `aiTools`, `storage` -> `other`) are
/// automatically normalized via [fromWire] and [PlatformCategoryJsonConverter].
enum PlatformCategory {
  @JsonValue('ai_tools')
  aiTools('ai_tools'),
  @JsonValue('video')
  video('video'),
  @JsonValue('music')
  music('music'),
  @JsonValue('vpn')
  vpn('vpn'),
  @JsonValue('other')
  other('other');

  const PlatformCategory(this.wireValue);

  /// Canonical SQL / JSON wire value (`ai_tools` | `video` | `music` | `vpn` |
  /// `other`).
  final String wireValue;

  /// Parses a canonical V2 wire value or normalizes legacy V1 values
  /// (`ai` -> [aiTools], `storage` -> [other]). Unknown or blank values fall
  /// back to [other].
  static PlatformCategory fromWire(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    return switch (normalized) {
      'ai_tools' || 'aitools' || 'ai' => PlatformCategory.aiTools,
      'video' => PlatformCategory.video,
      'music' => PlatformCategory.music,
      'vpn' => PlatformCategory.vpn,
      'storage' || 'other' || null || '' => PlatformCategory.other,
      _ => PlatformCategory.other,
    };
  }
}

/// JSON converter that accepts both canonical V2 (`ai_tools`) and legacy V1
/// (`ai`, `storage`) category strings and always emits canonical V2 values.
class PlatformCategoryJsonConverter
    implements JsonConverter<PlatformCategory, Object?> {
  const PlatformCategoryJsonConverter();

  @override
  PlatformCategory fromJson(Object? json) =>
      PlatformCategory.fromWire(json is String ? json : null);

  @override
  String toJson(PlatformCategory object) => object.wireValue;
}
