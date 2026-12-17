import 'dart:convert';

import 'package:drift/drift.dart';

import '../local/app_database.dart';
import '../remote/sync_remote_gateway.dart';

/// Persists per-table `(user_id, updated_at, last_id)` composite keyset pull
/// cursors in the local `device_settings` table (never synced, §5).
class SyncCursorStore {
  SyncCursorStore(this._db);

  final AppDatabase _db;

  static const _prefix = 'sync_cursor:';

  static String _key(String userId, SyncTable table) =>
      '$_prefix$userId:${table.remoteName}';

  /// Reads the last confirmed composite cursor for [userId] and [table],
  /// or `null` if no pull has succeeded yet. Supports legacy JSON payloads
  /// containing only `updated_at` (`lastId == null`).
  Future<SyncCursor?> read(String userId, SyncTable table) async {
    final row = await (_db.select(
      _db.deviceSettings,
    )..where((t) => t.key.equals(_key(userId, table)))).getSingleOrNull();
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.value);
      if (decoded is Map<String, Object?> && decoded['updated_at'] is String) {
        final rawLastId = decoded['last_id'];
        return SyncCursor(
          updatedAt: DateTime.parse(decoded['updated_at']! as String).toUtc(),
          lastId: rawLastId is String && rawLastId.isNotEmpty
              ? rawLastId
              : null,
        );
      }
    } on Object {
      return null;
    }
    return null;
  }

  /// Advances the composite cursor monotonically under `(updated_at, id)`
  /// ordering (never moves it backwards).
  Future<void> advance(String userId, SyncTable table, SyncCursor next) async {
    final normalized = SyncCursor(
      updatedAt: next.updatedAt.toUtc(),
      lastId: next.lastId,
    );
    final existing = await read(userId, table);
    if (existing != null && !normalized.isAfter(existing)) return;
    await _db
        .into(_db.deviceSettings)
        .insertOnConflictUpdate(
          DeviceSettingsCompanion.insert(
            key: _key(userId, table),
            value: jsonEncode({
              'updated_at': normalized.updatedAt.toIso8601String(),
              if (normalized.lastId != null) 'last_id': normalized.lastId,
            }),
          ),
        );
  }

  /// Clears all sync cursors stored on this device (called on sign-out).
  Future<void> clearAll() async {
    await (_db.delete(
      _db.deviceSettings,
    )..where((t) => t.key.like('$_prefix%'))).go();
  }
}
