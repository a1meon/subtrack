import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/plan_preset.dart';
import '../../domain/entities/platform.dart';
import '../../domain/entities/platform_category.dart';
import '../../domain/entities/read_channel.dart';

part 'platform_catalog_entry.freezed.dart';
part 'platform_catalog_entry.g.dart';

/// One entry of `assets/platforms.json` / the signed rule `index.json`
/// (docs/architecture.md §3.3, supports schema v1 and V2).
@freezed
abstract class PlatformCatalogEntry with _$PlatformCatalogEntry {
  const factory PlatformCatalogEntry({
    required String platformId,
    required String displayName,
    required String monogram,
    required PlatformColor color,
    @PlatformCategoryJsonConverter()
    @Default(PlatformCategory.other)
    PlatformCategory category,
    String? homepageUrl,
    @Default(false) bool supportsInAppRead,
    @ReadChannelJsonConverter() ReadChannel? readChannel,
    int? ruleVersion,
    @Default(<PlanPreset>[]) List<PlanPreset> planPresets,
  }) = _PlatformCatalogEntry;

  const PlatformCatalogEntry._();

  factory PlatformCatalogEntry.fromJson(Map<String, Object?> json) =>
      _$PlatformCatalogEntryFromJson(json);

  Platform toPlatform() => Platform(
    id: platformId,
    name: displayName,
    monogram: monogram,
    colorLight: color.light,
    colorDark: color.dark,
    homepageUrl: homepageUrl,
    category: category,
    readChannel: readChannel,
    planPresets: List.unmodifiable(planPresets),
    supportsWebReader: supportsInAppRead,
  );
}

/// Light / dark monogram background colours, `#RRGGBB`.
@freezed
abstract class PlatformColor with _$PlatformColor {
  const factory PlatformColor({required String light, required String dark}) =
      _PlatformColor;

  factory PlatformColor.fromJson(Map<String, Object?> json) =>
      _$PlatformColorFromJson(json);
}
