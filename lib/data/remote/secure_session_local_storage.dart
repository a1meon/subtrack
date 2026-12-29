import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/env.dart';
import '../../shared/app_logger.dart';

/// Minimal key-value interface over [FlutterSecureStorage] for testing.
abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  const FlutterSecureKeyValueStore([
    // The locally signed Mac build has no keychain access group, which the
    // data protection keychain requires; the login keychain works without.
    this._storage = const FlutterSecureStorage(
      mOptions: MacOsOptions(usesDataProtectionKeychain: !AppEnv.standaloneMac),
    ),
  ]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Persists the Supabase session in the platform keychain
/// (`flutter_secure_storage`, docs/architecture.md §7).
///
/// Unsigned macOS debug builds without `keychain-access-groups` fail keychain
/// calls with [PlatformException] (e.g. `-34018`); when that happens, this
/// storage logs once and transparently falls back to [fallback] so local
/// development and testing still work.
class SecureSessionLocalStorage extends LocalStorage {
  SecureSessionLocalStorage({
    required this.persistSessionKey,
    SecureKeyValueStore secureStore = const FlutterSecureKeyValueStore(),
    LocalStorage? fallback,
  }) : _secure = secureStore,
       _fallback =
           fallback ??
           SharedPreferencesLocalStorage(persistSessionKey: persistSessionKey);

  final String persistSessionKey;
  final SecureKeyValueStore _secure;
  final LocalStorage _fallback;

  bool _useFallback = false;
  bool _fallbackInitialized = false;

  Future<void> _activateFallback(Object error) async {
    if (!_useFallback) {
      _useFallback = true;
      appLogger.w(
        'Keychain unavailable for Supabase session storage; '
        'falling back to local preferences: ${error.runtimeType}',
      );
    }
    if (!_fallbackInitialized) {
      _fallbackInitialized = true;
      await _fallback.initialize();
    }
  }

  @override
  Future<void> initialize() async {
    try {
      // Probe keychain availability without mutating state.
      await _secure.read(persistSessionKey);
    } on PlatformException catch (e) {
      await _activateFallback(e);
    } on MissingPluginException catch (e) {
      await _activateFallback(e);
    }
  }

  @override
  Future<bool> hasAccessToken() async => (await accessToken()) != null;

  @override
  Future<String?> accessToken() async {
    if (_useFallback) return _fallback.accessToken();
    try {
      return await _secure.read(persistSessionKey);
    } on PlatformException catch (e) {
      await _activateFallback(e);
      return _fallback.accessToken();
    } on MissingPluginException catch (e) {
      await _activateFallback(e);
      return _fallback.accessToken();
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    if (_useFallback) {
      await _fallback.persistSession(persistSessionString);
      return;
    }
    try {
      await _secure.write(persistSessionKey, persistSessionString);
    } on PlatformException catch (e) {
      await _activateFallback(e);
      await _fallback.persistSession(persistSessionString);
    } on MissingPluginException catch (e) {
      await _activateFallback(e);
      await _fallback.persistSession(persistSessionString);
    }
  }

  @override
  Future<void> removePersistedSession() async {
    if (_useFallback) {
      await _fallback.removePersistedSession();
      return;
    }
    try {
      await _secure.delete(persistSessionKey);
    } on PlatformException catch (e) {
      await _activateFallback(e);
      await _fallback.removePersistedSession();
    } on MissingPluginException catch (e) {
      await _activateFallback(e);
      await _fallback.removePersistedSession();
    }
  }
}
