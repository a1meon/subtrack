import 'package:flutter_test/flutter_test.dart';
import 'package:session_webview/src/session_webview_events.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('URL changes reach the listener of their view id only', () {
    final events = SessionWebViewEvents.instance;
    final a = <Uri>[];
    final b = <Uri>[];
    events
      ..register(1, a.add)
      ..register(2, b.add)
      ..onUrlChanged(1, 'https://chatgpt.com/')
      ..onUrlChanged(3, 'https://other.example/');
    expect(a, [Uri.parse('https://chatgpt.com/')]);
    expect(b, isEmpty);
    events
      ..unregister(1)
      ..onUrlChanged(1, 'https://chatgpt.com/c');
    expect(a, hasLength(1));
  });
}
