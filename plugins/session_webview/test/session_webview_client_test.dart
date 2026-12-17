import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:session_webview/session_webview.dart';
import 'package:session_webview/session_webview_platform_interface.dart';
import 'package:session_webview/src/pigeon_session_webview.dart';

class _FakePlatform
    with MockPlatformInterfaceMixin
    implements SessionWebViewPlatform {
  final cleared = <String>[];

  @override
  Future<String> runSteps(
    String sessionKey,
    String stepsJson,
    List<String> allowedHosts,
  ) async => '{"session":{"ok":true}}';

  @override
  Future<void> clear(String sessionKey) async => cleared.add(sessionKey);
}

void main() {
  test('Pigeon implementation is the default instance', () {
    expect(SessionWebViewPlatform.instance, isA<PigeonSessionWebView>());
  });

  test('client delegates to the platform', () async {
    final fake = _FakePlatform();
    SessionWebViewPlatform.instance = fake;
    const client = SessionWebViewClient();

    final result = await client.runSteps('key', const [], allowedHosts: []);
    await client.clear('key');

    expect(result['session'], {'ok': true});
    expect(fake.cleared, ['key']);
  });
}
