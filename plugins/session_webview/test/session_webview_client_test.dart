import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:session_webview/session_webview.dart';
import 'package:session_webview/session_webview_platform_interface.dart';
import 'package:session_webview/src/messages.g.dart';
import 'package:session_webview/src/pigeon_session_webview.dart';

class _FakePlatform
    with MockPlatformInterfaceMixin
    implements SessionWebViewPlatform {
  final cleared = <String>[];
  final fillCalls =
      <({int viewId, String origin, String username, String password})>[];
  bool fillResult = true;

  @override
  Future<String> runSteps(
    String sessionKey,
    String stepsJson,
    List<String> allowedHosts,
  ) async => '{"session":{"ok":true}}';

  @override
  Future<void> clear(String sessionKey) async => cleared.add(sessionKey);

  @override
  Future<bool> fillCredential(
    int viewId,
    String expectedOrigin,
    String username,
    String password,
  ) async {
    fillCalls.add((
      viewId: viewId,
      origin: expectedOrigin,
      username: username,
      password: password,
    ));
    return fillResult;
  }
}

class _FakeKeychainApi implements KeychainVaultHostApi {
  final Map<String, String> storage = {};
  bool available = true;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> readSecret(String key) async => storage[key];

  @override
  Future<void> writeSecret(String key, String value) async {
    storage[key] = value;
  }

  @override
  Future<void> deleteSecret(String key) async {
    storage.remove(key);
  }

  @override
  Future<void> deleteAllSecrets() async {
    storage.clear();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Pigeon implementation is the default instance', () {
    expect(SessionWebViewPlatform.instance, isA<PigeonSessionWebView>());
  });

  test(
    'client delegates runSteps, clear, and fillCredential to platform',
    () async {
      final fake = _FakePlatform();
      SessionWebViewPlatform.instance = fake;
      const client = SessionWebViewClient();

      final result = await client.runSteps('key', const [], allowedHosts: []);
      await client.clear('key');
      final filled = await client.fillCredential(
        viewId: 42,
        expectedOrigin: 'https://auth.openai.com',
        username: 'alice@example.com',
        password: 'pw',
      );

      expect(result['session'], {'ok': true});
      expect(fake.cleared, ['key']);
      expect(filled, isTrue);
      expect(fake.fillCalls, hasLength(1));
      expect(fake.fillCalls.single.viewId, 42);
      expect(fake.fillCalls.single.origin, 'https://auth.openai.com');
      expect(fake.fillCalls.single.username, 'alice@example.com');
    },
  );

  test('KeychainVaultClient delegates CRUD operations to HostApi', () async {
    final api = _FakeKeychainApi();
    final client = KeychainVaultClient(api: api);

    expect(await client.isAvailable(), isTrue);
    expect(await client.readSecret('k1'), isNull);

    await client.writeSecret('k1', 'v1');
    expect(await client.readSecret('k1'), 'v1');

    await client.deleteSecret('k1');
    expect(await client.readSecret('k1'), isNull);

    await client.writeSecret('k2', 'v2');
    await client.deleteAllSecrets();
    expect(api.storage, isEmpty);
  });
}
