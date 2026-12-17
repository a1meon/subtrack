// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'platform_catalog_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PlatformCatalogEntry _$PlatformCatalogEntryFromJson(
  Map<String, dynamic> json,
) => _PlatformCatalogEntry(
  platformId: json['platformId'] as String,
  displayName: json['displayName'] as String,
  monogram: json['monogram'] as String,
  color: PlatformColor.fromJson(json['color'] as Map<String, dynamic>),
  category:
      $enumDecodeNullable(_$PlatformCategoryEnumMap, json['category']) ??
      PlatformCategory.other,
  homepageUrl: json['homepageUrl'] as String?,
  supportsInAppRead: json['supportsInAppRead'] as bool? ?? false,
  ruleVersion: (json['ruleVersion'] as num?)?.toInt(),
);

Map<String, dynamic> _$PlatformCatalogEntryToJson(
  _PlatformCatalogEntry instance,
) => <String, dynamic>{
  'platformId': instance.platformId,
  'displayName': instance.displayName,
  'monogram': instance.monogram,
  'color': instance.color,
  'category': _$PlatformCategoryEnumMap[instance.category]!,
  'homepageUrl': instance.homepageUrl,
  'supportsInAppRead': instance.supportsInAppRead,
  'ruleVersion': instance.ruleVersion,
};

const _$PlatformCategoryEnumMap = {
  PlatformCategory.ai: 'ai',
  PlatformCategory.video: 'video',
  PlatformCategory.music: 'music',
  PlatformCategory.storage: 'storage',
  PlatformCategory.other: 'other',
};

_PlatformColor _$PlatformColorFromJson(Map<String, dynamic> json) =>
    _PlatformColor(
      light: json['light'] as String,
      dark: json['dark'] as String,
    );

Map<String, dynamic> _$PlatformColorToJson(_PlatformColor instance) =>
    <String, dynamic>{'light': instance.light, 'dark': instance.dark};
