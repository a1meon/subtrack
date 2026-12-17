import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../local/app_database.dart';

/// Identifies the account that owns the local Drift database on this device.
@immutable
class SyncLocalOwner {
  const SyncLocalOwner({required this.userId, required this.email});

  final String userId;
  final String email;

  @override
  bool operator ==(Object other) =>
      other is SyncLocalOwner && other.userId == userId && other.email == email;

  @override
  int get hashCode => Object.hash(userId, email);
}

/// Persists device-local sync metadata (local data owner and last synced time)
/// directly in the `device_settings` table (never synced).
class SyncMetadataStore {
  SyncMetadataStore(this._db);

  final AppDatabase _db;

  static const _ownerKey = 'sync_local_owner';
  static const _lastSyncedPrefix = 'sync_last_synced_at:';

  Future<SyncLocalOwner?> readLocalOwner() async {
    final row = await (_db.select(
      _db.deviceSettings,
    )..where((t) => t.key.equals(_ownerKey))).getSingleOrNull();
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.value);
      if (decoded is Map<String, Object?> &&
          decoded['user_id'] is String &&
          (decoded['user_id']! as String).isNotEmpty) {
        return SyncLocalOwner(
          userId: decoded['user_id']! as String,
          email: decoded['email'] as String? ?? '',
        );
      }
    } on Object {
      return null;
    }
    return null;
  }

  Future<void> writeLocalOwner(SyncLocalOwner owner) async {
    await _db
        .into(_db.deviceSettings)
        .insertOnConflictUpdate(
          DeviceSettingsCompanion.insert(
            key: _ownerKey,
            value: jsonEncode({'user_id': owner.userId, 'email': owner.email}),
          ),
        );
  }

  Future<DateTime?> readLastSyncedAt(String userId) async {
    final row =
        await (_db.select(_db.deviceSettings)
              ..where((t) => t.key.equals('$_lastSyncedPrefix$userId')))
            .getSingleOrNull();
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.value);
      if (decoded is Map<String, Object?> &&
          decoded['last_synced_at'] is String) {
        return DateTime.parse(decoded['last_synced_at']! as String).toUtc();
      }
    } on Object {
      return null;
    }
    return null;
  }

  Future<void> writeLastSyncedAt(String userId, DateTime syncedAt) async {
    await _db
        .into(_db.deviceSettings)
        .insertOnConflictUpdate(
          DeviceSettingsCompanion.insert(
            key: '$_lastSyncedPrefix$userId',
            value: jsonEncode({
              'last_synced_at': syncedAt.toUtc().toIso8601String(),
            }),
          ),
        );
  }
}
