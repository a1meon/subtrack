import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../local/app_database.dart';

/// Whitelist DTO for `public.custom_platforms` (docs/architecture.md §4, §5).
///
/// Converted directly from/to Drift [CustomPlatformRow] without altering the
/// `Platform` domain entity. Local-only columns (`local_icon_path`,
/// `local_updated_at`, `dirty`, `synced_at`) are never serialized.
@immutable
class CustomPlatformDto {
  const CustomPlatformDto({
    required this.id,
    required this.userId,
    required this.name,
    this.monogram,
    this.iconEmoji,
    this.homepageUrl,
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
      serverUpdatedAt: row.serverUpdatedAt?.toUtc(),
      deletedAt: row.deletedAt?.toUtc(),
    );
  }

  factory CustomPlatformDto.fromRemoteJson(Map<String, Object?> json) =>
      CustomPlatformDto(
        id: json['id']! as String,
        userId: json['user_id']! as String,
        name: json['name']! as String,
        monogram: json['monogram'] as String?,
        iconEmoji: json['icon_emoji'] as String?,
        homepageUrl: json['homepage_url'] as String?,
        serverUpdatedAt: DateTime.parse(json['updated_at']! as String).toUtc(),
        deletedAt: json['deleted_at'] == null
            ? null
            : DateTime.parse(json['deleted_at']! as String).toUtc(),
      );

  final String id;
  final String userId;
  final String name;
  final String? monogram;
  final String? iconEmoji;
  final String? homepageUrl;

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
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
  };

  /// Maps a server-confirmed DTO to a clean local Drift companion while
  /// preserving local-only [existingLocalIconPath].
  CustomPlatformsCompanion toLocalCompanion({
    required DateTime syncedAt,
    String? existingLocalIconPath,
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
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
    deletedAt: deletedAt,
  );
}
