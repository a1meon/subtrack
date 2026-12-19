import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../../domain/entities/platform_category.dart';
import '../../../domain/entities/read_channel.dart';
import '../../local/app_database.dart';

/// Whitelist DTO for `public.custom_platforms` (docs/architecture.md §4, §5,
/// `0002` V2 migration).
///
/// Converted directly from/to Drift [CustomPlatformRow]. Local-only columns
/// (`local_icon_path`, `local_updated_at`, `dirty`, `synced_at`) and any
/// secrets (subscription URLs, API keys, passwords, tokens) are NEVER
/// serialized. [readChannel] stores ONLY the channel type enum.
@immutable
class CustomPlatformDto {
  const CustomPlatformDto({
    required this.id,
    required this.userId,
    required this.name,
    this.monogram,
    this.iconEmoji,
    this.homepageUrl,
    this.category = PlatformCategory.other,
    this.readChannel,
    this.serverUpdatedAt,
    this.deletedAt,
  });

  factory CustomPlatformDto.fromRow(
    CustomPlatformRow row, {
    required String userId,
  }) {
    final effectiveUserId = row.userId ?? userId;
    if (effectiveUserId.isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'must not be empty');
    }
    return CustomPlatformDto(
      id: row.id,
      userId: effectiveUserId,
      name: row.name,
      monogram: row.monogram,
      iconEmoji: row.iconEmoji,
      homepageUrl: row.homepageUrl,
      category: row.category,
      readChannel: row.readChannel,
      serverUpdatedAt: row.serverUpdatedAt?.toUtc(),
      deletedAt: row.deletedAt?.toUtc(),
    );
  }

  factory CustomPlatformDto.fromRemoteJson(Map<String, Object?> json) {
    final rawReadChannel = json['read_channel'] as String?;
    return CustomPlatformDto(
      id: json['id']! as String,
      userId: json['user_id']! as String,
      name: json['name']! as String,
      monogram: json['monogram'] as String?,
      iconEmoji: json['icon_emoji'] as String?,
      homepageUrl: json['homepage_url'] as String?,
      category: PlatformCategory.fromWire(json['category'] as String?),
      readChannel: rawReadChannel == null
          ? null
          : ReadChannel.fromWire(rawReadChannel),
      serverUpdatedAt: DateTime.parse(json['updated_at']! as String).toUtc(),
      deletedAt: json['deleted_at'] == null
          ? null
          : DateTime.parse(json['deleted_at']! as String).toUtc(),
    );
  }

  final String id;
  final String userId;
  final String name;
  final String? monogram;
  final String? iconEmoji;
  final String? homepageUrl;
  final PlatformCategory category;

  /// Read channel type enum ONLY (`sub_url` | `tpl_v2board` | `tpl_sspanel` |
  /// `api_key`). NEVER stores URLs or secrets.
  final ReadChannel? readChannel;

  /// Server-authoritative `updated_at`; null until returned by Supabase.
  final DateTime? serverUpdatedAt;
  final DateTime? deletedAt;

  /// Explicit whitelist payload for `public.custom_platforms` upsert.
  ///
  /// `updated_at` and `created_at` are enforced by the server trigger and
  /// intentionally omitted; local-only columns are never included.
  Map<String, Object?> toRemoteJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'monogram': monogram,
    'icon_emoji': iconEmoji,
    'homepage_url': homepageUrl,
    // custom_platforms_category_chk in migration 0002. Subscription-level
    // choices travel separately in subscriptions.manual_fields.
    'category': category.supportsV2PlatformSync ? category.wireValue : 'other',
    'read_channel': readChannel?.wireValue,
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
  };

  /// Maps a server-confirmed DTO to a clean local Drift companion while
  /// preserving local-only [existingLocalIconPath].
  CustomPlatformsCompanion toLocalCompanion({
    required DateTime syncedAt,
    String? existingLocalIconPath,
    PlatformCategory? existingCategory,
  }) {
    final serverTime = serverUpdatedAt?.toUtc();
    if (serverTime == null) {
      throw StateError('serverUpdatedAt is required to write a synced row');
    }
    return CustomPlatformsCompanion(
      id: Value(id),
      userId: Value(userId),
      name: Value(name),
      monogram: Value(monogram),
      iconEmoji: Value(iconEmoji),
      homepageUrl: Value(homepageUrl),
      // A V2 echo of our fallback must not erase the local default.
      category: Value(
        category == PlatformCategory.other &&
                existingCategory != null &&
                !existingCategory.supportsV2PlatformSync
            ? existingCategory
            : category,
      ),
      readChannel: Value(readChannel),
      localIconPath: Value(existingLocalIconPath),
      localUpdatedAt: Value(serverTime),
      serverUpdatedAt: Value(serverTime),
      deletedAt: Value(deletedAt?.toUtc()),
      dirty: const Value(false),
      syncedAt: Value(syncedAt.toUtc()),
    );
  }

  CustomPlatformDto copyWith({DateTime? serverUpdatedAt}) => CustomPlatformDto(
    id: id,
    userId: userId,
    name: name,
    monogram: monogram,
    iconEmoji: iconEmoji,
    homepageUrl: homepageUrl,
    category: category,
    readChannel: readChannel,
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
    deletedAt: deletedAt,
  );
}
