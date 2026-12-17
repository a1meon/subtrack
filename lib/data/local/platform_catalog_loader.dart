import 'dart:convert';

import 'package:flutter/services.dart';

import 'platform_catalog_entry.dart';

/// Loads the built-in platform catalog bundled as `assets/platforms.json`.
///
/// TODO(B6): prefer the newer catalog from the verified rule `index.json`
/// (§3.3) and fall back to this bundled copy.
class PlatformCatalogLoader {
  const PlatformCatalogLoader({this.assetPath = 'assets/platforms.json'});

  final String assetPath;

  Future<List<PlatformCatalogEntry>> load(AssetBundle bundle) async {
    final raw = await bundle.loadString(assetPath);
    final json = jsonDecode(raw) as Map<String, Object?>;
    final platforms = json['platforms'] as List<Object?>;
    return [
      for (final p in platforms)
        PlatformCatalogEntry.fromJson(p as Map<String, Object?>),
    ];
  }
}
