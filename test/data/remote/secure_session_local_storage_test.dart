import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/remote/secure_session_local_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MemorySecureStore implements SecureKeyValueStore {
  final data = <String, String>{};
  bool fail = false;

  @override
  Future<String?> read(String key) async {
    if (fail) throw PlatformException(code: '-34018', message: 'keychain');
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (fail) throw PlatformException(code: '-34018', message: 'keychain');
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (fail) throw PlatformException(code: '-34018', message: 'keychain');
    data.remove(key);
  }
}

class _MemoryFallbackStorage extends LocalStorage {
  bool initialized = false;
  String? value;

  @override
  Future<void> initialize() async => initialized = true;

  @override
  Future<bool> hasAccessToken() async => value != null;

  @override
  Future<String?> accessToken() async => value;

  @override
  Future<void> persistSession(String persistSessionString) async =>
      value = persistSessionString;

  @override
  Future<void> removePersistedSession() async => value = null;
}

void main() {
  test('uses secure keychain store when available', () async {
    final secure = _MemorySecureStore();
    final fallback = _MemoryFallbackStorage();
    final storage = SecureSessionLocalStorage(
      persistSessionKey: 'session',
      secureStore: secure,
      fallback: fallback,
    );

    await storage.initialize();
    expect(fallback.initialized, isFalse);
    expect(await storage.hasAccessToken(), isFalse);

    await storage.persistSession('{"token":"abc"}');
    expect(await storage.hasAccessToken(), isTrue);
    expect(await storage.accessToken(), '{"token":"abc"}');
    expect(secure.data['session'], '{"token":"abc"}');
    expect(fallback.value, isNull);

    await storage.removePersistedSession();
    expect(await storage.hasAccessToken(), isFalse);
  });

  test('falls back cleanly when keychain throws PlatformException', () async {
    final secure = _MemorySecureStore()..fail = true;
    final fallback = _MemoryFallbackStorage();
    final storage = SecureSessionLocalStorage(
      persistSessionKey: 'session',
      secureStore: secure,
      fallback: fallback,
    );

    await storage.initialize();
    expect(fallback.initialized, isTrue);

    await storage.persistSession('{"token":"xyz"}');
    expect(await storage.hasAccessToken(), isTrue);
    expect(await storage.accessToken(), '{"token":"xyz"}');
    expect(fallback.value, '{"token":"xyz"}');

    await storage.removePersistedSession();
    expect(await storage.hasAccessToken(), isFalse);
  });
}
