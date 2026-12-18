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
  category: json['category'] == null
      ? PlatformCategory.other
      : const PlatformCategoryJsonConverter().fromJson(json['category']),
  homepageUrl: json['homepageUrl'] as String?,
  supportsInAppRead: json['supportsInAppRead'] as bool? ?? false,
  readChannel: const ReadChannelJsonConverter().fromJson(json['readChannel']),
  ruleVersion: (json['ruleVersion'] as num?)?.toInt(),
  planPresets:
      (json['planPresets'] as List<dynamic>?)
          ?.map((e) => PlanPreset.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <PlanPreset>[],
);

Map<String, dynamic> _$PlatformCatalogEntryToJson(
  _PlatformCatalogEntry instance,
) => <String, dynamic>{
  'platformId': instance.platformId,
  'displayName': instance.displayName,
  'monogram': instance.monogram,
  'color': instance.color,
  'category': const PlatformCategoryJsonConverter().toJson(instance.category),
  'homepageUrl': instance.homepageUrl,
  'supportsInAppRead': instance.supportsInAppRead,
  'readChannel': const ReadChannelJsonConverter().toJson(instance.readChannel),
  'ruleVersion': instance.ruleVersion,
  'planPresets': instance.planPresets,
};

_PlatformColor _$PlatformColorFromJson(Map<String, dynamic> json) =>
    _PlatformColor(
      light: json['light'] as String,
      dark: json['dark'] as String,
    );

Map<String, dynamic> _$PlatformColorToJson(_PlatformColor instance) =>
    <String, dynamic>{'light': instance.light, 'dark': instance.dark};
