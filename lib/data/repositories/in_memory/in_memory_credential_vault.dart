import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../domain/services/clock.dart';
import '../credential_vault.dart';

/// In-memory [CredentialVault] for fake-data mode and unit/widget tests.
class InMemoryCredentialVault implements CredentialVault {
  InMemoryCredentialVault({
    required this._clock,
    this._available = true,
    this._uuid = const Uuid(),
  });

  final Clock _clock;
  final Uuid _uuid;
  bool _available;

  final Map<String, CredentialSecret> _items = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  bool _disposed = false;

  /// Toggles simulated Keychain availability in tests.
  set available(bool value) => _available = value;

  @override
  Future<bool> isAvailable() async => _available;

  @override
  Stream<List<SavedCredentialMeta>> watchAll() {
    late final StreamController<List<SavedCredentialMeta>> controller;
    StreamSubscription<void>? sub;
    controller = StreamController<List<SavedCredentialMeta>>(
      onListen: () {
        controller.add(_sortedMeta());
        sub = _changes.stream.listen((_) {
          if (!controller.isClosed) controller.add(_sortedMeta());
        });
      },
      onCancel: () {
        unawaited(sub?.cancel());
      },
    );
    return controller.stream;
  }

  @override
  Future<List<SavedCredentialMeta>> listAll() async =>
      _available ? _sortedMeta() : const [];

  @override
  Future<List<SavedCredentialMeta>> listForOrigin(
    String origin, {
    String? preferredAccountId,
  }) async {
    if (!_available) return const [];
    final canonical = normalizeCanonicalOrigin(origin);
    if (canonical == null) return const [];
    final matches = [
      for (final item in _items.values)
        if (item.meta.origin == canonical) item.meta,
    ];
    matches.sort((a, b) {
      if (preferredAccountId != null) {
        final aPreferred = a.accountId == preferredAccountId;
        final bPreferred = b.accountId == preferredAccountId;
        if (aPreferred != bPreferred) return aPreferred ? -1 : 1;
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return List.unmodifiable(matches);
  }

  @override
  Future<CredentialSecret?> readForAutoFill({
    required String origin,
    String? accountId,
  }) async {
    if (!_available) return null;
    final canonical = normalizeCanonicalOrigin(origin);
    if (canonical == null) return null;
    final candidates = await listForOrigin(
      canonical,
      preferredAccountId: accountId,
    );
    if (candidates.isEmpty) return null;

    SavedCredentialMeta? chosen;
    if (accountId != null) {
      for (final c in candidates) {
        if (c.accountId == accountId) {
          chosen = c;
          break;
        }
      }
    }
    if (chosen == null && candidates.length == 1) {
      chosen = candidates.single;
    }
    if (chosen == null) return null;

    return readById(chosen.id, expectedOrigin: canonical);
  }

  @override
  Future<CredentialSecret?> readById(
    String credentialId, {
    required String expectedOrigin,
  }) async {
    if (!_available) return null;
    final canonicalExpected = normalizeCanonicalOrigin(expectedOrigin);
    if (canonicalExpected == null) return null;
    final item = _items[credentialId];
    if (item == null || item.meta.origin != canonicalExpected) return null;
    return item;
  }

  @override
  Future<SavedCredentialMeta> saveOrUpdate({
    required String origin,
    required String username,
    required String password,
    String? accountId,
  }) async {
    final canonical = normalizeCanonicalOrigin(origin);
    if (canonical == null) {
      throw ArgumentError.value(
        origin,
        'origin',
        'Must be a valid HTTPS origin',
      );
    }
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty) {
      throw ArgumentError.value(username, 'username', 'Must not be empty');
    }
    if (password.isEmpty) {
      throw ArgumentError('password must not be empty');
    }
    if (!_available) {
      throw const CredentialVaultUnavailableException();
    }

    final now = _clock.now().toUtc();
    final lowerUser = cleanUsername.toLowerCase();
    CredentialSecret? existing;
    for (final item in _items.values) {
      if (item.meta.origin == canonical &&
          item.meta.username.toLowerCase() == lowerUser) {
        existing = item;
        break;
      }
    }

    final SavedCredentialMeta meta;
    if (existing != null) {
      meta = existing.meta.copyWith(
        username: cleanUsername,
        accountId: accountId ?? existing.meta.accountId,
        updatedAt: now,
      );
    } else {
      meta = SavedCredentialMeta(
        id: _uuid.v4(),
        origin: canonical,
        username: cleanUsername,
        accountId: accountId,
        updatedAt: now,
      );
    }
    _items[meta.id] = CredentialSecret(meta: meta, password: password);
    _notifyChanged();
    return meta;
  }

  @override
  Future<void> delete(String credentialId) async {
    if (!_available) return;
    if (_items.remove(credentialId) != null) {
      _notifyChanged();
    }
  }

  @override
  Future<void> deleteAll() async {
    if (!_available) return;
    if (_items.isNotEmpty) {
      _items.clear();
      _notifyChanged();
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _changes.close();
  }

  List<SavedCredentialMeta> _sortedMeta() {
    if (!_available) return const [];
    final list = [for (final item in _items.values) item.meta]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List.unmodifiable(list);
  }

  void _notifyChanged() {
    if (!_disposed && !_changes.isClosed) {
      _changes.add(null);
    }
  }
}
