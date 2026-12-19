import 'package:flutter_test/flutter_test.dart';
import 'package:session_webview/src/session_webview_events.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all five events route to the listener of their view id only', () {
    final events = SessionWebViewEvents.instance;
    final urlsA = <Uri>[];
    final urlsB = <Uri>[];
    final statuses = <String>[];
    final blockedA = <String>[];
    final detectedA = <(String, bool)>[];
    final submittedA = <(String, String, String)>[];

    events
      ..register(
        1,
        SessionWebViewEventHandlers(
          onUrlChanged: urlsA.add,
          onNavigationStatus: statuses.add,
          onBlockedThirdPartyAuth: blockedA.add,
          onLoginFormDetected: (origin, hasPwd) =>
              detectedA.add((origin, hasPwd)),
          onCredentialSubmitted: (origin, user, pass) =>
              submittedA.add((origin, user, pass)),
        ),
      )
      ..register(2, SessionWebViewEventHandlers(onUrlChanged: urlsB.add))
      ..onUrlChanged(1, 'https://chatgpt.com/')
      ..onNavigationStatus(1, 'loading')
      ..onNavigationStatus(2, 'blocked')
      ..onNavigationStatus(1, 'blank')
      ..onUrlChanged(3, 'https://other.example/')
      ..onBlockedThirdPartyAuth(1, 'accounts.google.com')
      ..onBlockedThirdPartyAuth(2, 'github.com')
      ..onLoginFormDetected(1, 'https://auth.openai.com', true)
      ..onCredentialSubmitted(
        1,
        'https://auth.openai.com',
        'alice@example.com',
        'super-secret',
      );

    expect(urlsA, [Uri.parse('https://chatgpt.com/')]);
    expect(urlsB, isEmpty);
    expect(blockedA, ['accounts.google.com']);
    expect(detectedA, [('https://auth.openai.com', true)]);
    expect(submittedA, [
      ('https://auth.openai.com', 'alice@example.com', 'super-secret'),
    ]);

    events
      ..unregister(1)
      ..onNavigationStatus(1, 'timeout')
      ..onUrlChanged(1, 'https://chatgpt.com/c')
      ..onBlockedThirdPartyAuth(1, 'appleid.apple.com')
      ..onLoginFormDetected(1, 'https://auth.openai.com', false)
      ..onCredentialSubmitted(1, 'https://auth.openai.com', 'bob', 'pw2');

    expect(statuses, ['loading', 'blank']);
    expect(urlsA, hasLength(1));
    expect(blockedA, hasLength(1));
    expect(detectedA, hasLength(1));
    expect(submittedA, hasLength(1));
    events.unregister(2);
  });
}
