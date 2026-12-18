import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/entities/platform_category.dart';
import 'platform_catalog_entry.dart';

/// Loads the built-in platform catalog bundled as `assets/platforms.json`
/// (supports both schema v1 and V2 `schema: 2`, docs/architecture.md §3.3).
class PlatformCatalogLoader {
  const PlatformCatalogLoader({this.assetPath = 'assets/platforms.json'});

  final String assetPath;

  Future<List<PlatformCatalogEntry>> load(AssetBundle bundle) async {
    final raw = await bundle.loadString(assetPath);
    return parseJsonString(raw);
  }

  /// Parses a catalog JSON document (`assets/platforms.json` or `index.json`).
  static List<PlatformCatalogEntry> parseJsonString(String raw) {
    final json = jsonDecode(raw) as Map<String, Object?>;
    final schema = json['schema'];
    if (schema is! int || (schema != 1 && schema != 2)) {
      throw FormatException('Unsupported platform catalog schema: $schema');
    }
    final platforms = json['platforms'] as List<Object?>;
    return [
      for (final p in platforms)
        PlatformCatalogEntry.fromJson(p as Map<String, Object?>),
    ];
  }

  /// Filters catalog entries by [category] (`null` returns all entries).
  static List<PlatformCatalogEntry> filterByCategory(
    Iterable<PlatformCatalogEntry> entries,
    PlatformCategory? category,
  ) {
    if (category == null) return List.unmodifiable(entries);
    return List.unmodifiable([
      for (final e in entries)
        if (e.category == category) e,
    ]);
  }
}
