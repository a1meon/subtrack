import 'package:json_annotation/json_annotation.dart';

/// Canonical catalog / local SQL categories. The V2 remote custom platform
/// table still accepts only the original five values.
enum PlatformCategory {
  @JsonValue('ai_tools')
  aiTools('ai_tools'),
  @JsonValue('video')
  video('video'),
  @JsonValue('music')
  music('music'),
  @JsonValue('vpn')
  vpn('vpn'),
  @JsonValue('design')
  design('design'),
  @JsonValue('development')
  development('development'),
  @JsonValue('cloud_storage')
  cloudStorage('cloud_storage'),
  @JsonValue('productivity')
  productivity('productivity'),
  @JsonValue('membership')
  membership('membership'),
  @JsonValue('security')
  security('security'),
  @JsonValue('other')
  other('other');

  const PlatformCategory(this.wireValue);

  final String wireValue;

  bool get supportsV2PlatformSync => switch (this) {
    aiTools || video || music || vpn || other => true,
    _ => false,
  };

  /// Keep legacy V1 "storage" in its historical fallback bucket. Only
  /// "cloud_storage" identifies the new category.
  static PlatformCategory fromWire(String? raw) {
    final key = raw?.trim().toLowerCase();
    if (key == 'ai' || key == 'aitools') return aiTools;
    return values.where((c) => c.wireValue == key).firstOrNull ?? other;
  }
}

class PlatformCategoryJsonConverter
    implements JsonConverter<PlatformCategory, Object?> {
  const PlatformCategoryJsonConverter();

  @override
  PlatformCategory fromJson(Object? json) =>
      PlatformCategory.fromWire(json is String ? json : null);

  @override
  String toJson(PlatformCategory object) => object.wireValue;
}
