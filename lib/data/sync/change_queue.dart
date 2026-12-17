import 'dart:async';

import '../local/app_database.dart';
import '../remote/sync_remote_gateway.dart';
import 'sync_dirty.dart';

/// Watches local Drift sync tables for dirty rows and triggers [onDirty] after
/// a debounce window (default 2 seconds, docs/architecture.md §5).
///
/// The queue itself is durably backed by the SQLite `dirty` / `serverUpdatedAt`
/// columns so offline edits survive app restarts.
class ChangeQueue {
  ChangeQueue({
    required this._db,
    required this._onDirty,
    this._debounce = const Duration(seconds: 2),
    this._emitInitial = false,
  });

  final AppDatabase _db;
  final void Function() _onDirty;
  final Duration _debounce;
  final bool _emitInitial;

  final List<StreamSubscription<Object?>> _subs = [];
  final Map<SyncTable, String> _lastSignatures = {};
  Timer? _timer;
  bool _started = false;
  bool _disposed = false;

  /// Begins watching all three synced tables. Idempotent.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _subs
      ..add(
        _db.select(_db.customPlatforms).watch().listen((rows) {
          final entries = [
            for (final r in rows)
              if (isRowDirty(
                dirty: r.dirty,
                serverUpdatedAt: r.serverUpdatedAt,
              ))
                '${r.id}:${r.localUpdatedAt.toUtc().toIso8601String()}',
          ]..sort();
          _handleUpdate(SyncTable.customPlatforms, entries.join('|'));
        }),
      )
      ..add(
        _db.select(_db.accounts).watch().listen((rows) {
          final entries = [
            for (final r in rows)
              if (isRowDirty(
                dirty: r.dirty,
                serverUpdatedAt: r.serverUpdatedAt,
              ))
                '${r.id}:${r.localUpdatedAt.toUtc().toIso8601String()}',
          ]..sort();
          _handleUpdate(SyncTable.accounts, entries.join('|'));
        }),
      )
      ..add(
        _db.select(_db.subscriptions).watch().listen((rows) {
          final entries = [
            for (final r in rows)
              if (isRowDirty(
                dirty: r.dirty,
                serverUpdatedAt: r.serverUpdatedAt,
              ))
                '${r.id}:${r.localUpdatedAt.toUtc().toIso8601String()}',
          ]..sort();
          _handleUpdate(SyncTable.subscriptions, entries.join('|'));
        }),
      );
  }

  void _handleUpdate(SyncTable table, String signature) {
    if (_disposed) return;
    final hadBaseline = _lastSignatures.containsKey(table);
    final previous = _lastSignatures[table];
    _lastSignatures[table] = signature;

    if (!hadBaseline && !_emitInitial) return;
    if (signature.isEmpty || signature == previous) return;

    _timer?.cancel();
    _timer = Timer(_debounce, () {
      if (_disposed) return;
      _onDirty();
    });
  }

  /// Returns true if any synced table currently has a dirty row queued locally.
  Future<bool> hasPendingChanges() async {
    final platforms = await _db.select(_db.customPlatforms).get();
    if (platforms.any(
      (r) => isRowDirty(dirty: r.dirty, serverUpdatedAt: r.serverUpdatedAt),
    )) {
      return true;
    }
    final accounts = await _db.select(_db.accounts).get();
    if (accounts.any(
      (r) => isRowDirty(dirty: r.dirty, serverUpdatedAt: r.serverUpdatedAt),
    )) {
      return true;
    }
    final subscriptions = await _db.select(_db.subscriptions).get();
    return subscriptions.any(
      (r) => isRowDirty(dirty: r.dirty, serverUpdatedAt: r.serverUpdatedAt),
    );
  }

  /// Cancels all table watches and any pending debounce timer.
  Future<void> dispose() async {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    for (final sub in _subs) {
      await sub.cancel();
    }
    _subs.clear();
  }
}
