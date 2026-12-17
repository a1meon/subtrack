import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/login_spec.dart';

void main() {
  final spec = LoginSpec(
    sessionKey: 'k',
    loginUrl: Uri.parse('https://chatgpt.com/auth/login'),
    allowedHosts: const ['chatgpt.com', '*.openai.com'],
    isLoggedIn: (url) => url.path == '/',
  );

  test('allowsHost: exact hosts and *. wildcards, case-insensitive', () {
    expect(spec.allowsHost('chatgpt.com'), isTrue);
    expect(spec.allowsHost('ChatGPT.com'), isTrue);
    expect(spec.allowsHost('auth.openai.com'), isTrue);
    expect(spec.allowsHost('openai.com'), isFalse);
    expect(spec.allowsHost('evilopenai.com'), isFalse);
    expect(spec.allowsHost('accounts.google.com'), isFalse);
  });

  test('isLoggedIn delegates to the rule; toString hides the session', () {
    expect(spec.isLoggedIn(Uri.parse('https://chatgpt.com/')), isTrue);
    expect(spec.isLoggedIn(spec.loginUrl), isFalse);
    expect(spec.toString(), isNot(contains('k)')));
    expect(spec.toString(), contains('chatgpt.com'));
  });
}
