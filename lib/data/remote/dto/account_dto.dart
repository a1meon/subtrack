import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../../domain/entities/read_status.dart';
import '../../local/app_database.dart';

/// Whitelist DTO for `public.accounts` (docs/architecture.md §4, §5).
///
/// Converted directly from/to Drift [AccountRow] without modifying the
/// `Account` domain entity. Strictly excludes `session_key`, `last_read_at`,
/// `read_status`, `local_updated_at`, `dirty`, and `synced_at`.
@immutable
class AccountDto {
  const AccountDto({
    required this.id,
    required this.userId,
    required this.platformId,
    required this.label,
    this.note,
    this.serverUpdatedAt,
    this.deletedAt,
  });

  factory AccountDto.fromRow(AccountRow row, {required String userId}) {
    final effectiveUserId = row.userId ?? userId;
    if (effectiveUserId.isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'must not be empty');
    }
    return AccountDto(
      id: row.id,
      userId: effectiveUserId,
      platformId: row.platformId,
      label: row.label,
      note: row.note,
      serverUpdatedAt: row.serverUpdatedAt?.toUtc(),
      deletedAt: row.deletedAt?.toUtc(),
    );
  }

  factory AccountDto.fromRemoteJson(Map<String, Object?> json) => AccountDto(
    id: json['id']! as String,
    userId: json['user_id']! as String,
    platformId: json['platform_id']! as String,
    label: json['label']! as String,
    note: json['note'] as String?,
    serverUpdatedAt: DateTime.parse(json['updated_at']! as String).toUtc(),
    deletedAt: json['deleted_at'] == null
        ? null
        : DateTime.parse(json['deleted_at']! as String).toUtc(),
  );

  final String id;
  final String userId;
  final String platformId;
  final String label;
  final String? note;

  /// Server-authoritative `updated_at`; null until returned by Supabase.
  final DateTime? serverUpdatedAt;
  final DateTime? deletedAt;

  /// Explicit whitelist payload for `public.accounts` upsert.
  ///
  /// Never includes `session_key`, `last_read_at`, `read_status`,
  /// `local_updated_at`, `dirty`, or `synced_at`.
  Map<String, Object?> toRemoteJson() => {
    'id': id,
    'user_id': userId,
    'platform_id': platformId,
    'label': label,
    'note': note,
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
  };

  /// Maps a server-confirmed DTO to a clean local Drift companion while
  /// preserving local-only WebView session and reader status fields.
  AccountsCompanion toLocalCompanion({
    required DateTime syncedAt,
    required String sessionKey,
    DateTime? existingLastReadAt,
    ReadStatus existingReadStatus = ReadStatus.never,
  }) {
    final serverTime = serverUpdatedAt?.toUtc();
    if (serverTime == null) {
      throw StateError('serverUpdatedAt is required to write a synced row');
    }
    return AccountsCompanion(
      id: Value(id),
      userId: Value(userId),
      platformId: Value(platformId),
      label: Value(label),
      note: Value(note),
      sessionKey: Value(sessionKey),
      lastReadAt: Value(existingLastReadAt?.toUtc()),
      readStatus: Value(existingReadStatus),
      localUpdatedAt: Value(serverTime),
      serverUpdatedAt: Value(serverTime),
      deletedAt: Value(deletedAt?.toUtc()),
      dirty: const Value(false),
      syncedAt: Value(syncedAt.toUtc()),
    );
  }

  AccountDto copyWith({DateTime? serverUpdatedAt}) => AccountDto(
    id: id,
    userId: userId,
    platformId: platformId,
    label: label,
    note: note,
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
    deletedAt: deletedAt,
  );
}
