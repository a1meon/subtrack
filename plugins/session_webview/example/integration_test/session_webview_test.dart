// Runs the native session_webview against public test hosts (needs network):
//   cd plugins/session_webview/example
//   flutter test integration_test -d macos
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:session_webview/session_webview.dart';

const accountA = '6f1c2b1e-0000-4000-8000-00000000000a';
const accountB = '6f1c2b1e-0000-4000-8000-00000000000b';
const hosts = ['httpbin.org'];
const client = SessionWebViewClient();

Future<Object?> readCookie(String sessionKey) async {
  final result = await client.runSteps(sessionKey, const [
    {
      'id': 'c',
      'type': 'fetchJson',
      'url': 'https://httpbin.org/cookies',
      'extract': {'acct': r'$.cookies.acct'},
    },
  ], allowedHosts: hosts);
  return (result['c']! as Map<String, Object?>)['acct'];
}

Matcher throwsCode(String code) =>
    throwsA(isA<PlatformException>().having((e) => e.code, 'code', code));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await client.clear(accountA);
    await client.clear(accountB);
  });

  testWidgets('sessions are isolated per account and persist', (_) async {
    final set = await client.runSteps(accountA, const [
      {
        'id': 'set',
        'type': 'navigate',
        'url': 'https://httpbin.org/cookies/set?acct=A',
      },
    ], allowedHosts: hosts);
    expect((set['set']! as Map)['url'], 'https://httpbin.org/cookies');

    expect(await readCookie(accountA), 'A');
    expect(await readCookie(accountB), isNull);
    // A new runner (new off-screen web view) still sees A's cookie.
    expect(await readCookie(accountA), 'A');

    await client.clear(accountA);
    expect(await readCookie(accountA), isNull);
  });

  testWidgets('sensitive values feed templates but are not returned', (
    _,
  ) async {
    await client.runSteps(accountB, const [
      {
        'id': 'set',
        'type': 'navigate',
        'url': 'https://httpbin.org/cookies/set?acct=B',
      },
    ], allowedHosts: hosts);
    final result = await client.runSteps(accountB, const [
      {
        'id': 'session',
        'type': 'fetchJson',
        'url': 'https://httpbin.org/cookies',
        'extract': {'token': r'$.cookies.acct'},
        'sensitive': ['token'],
      },
      {
        'id': 'echo',
        'type': 'fetchJson',
        'url': 'https://httpbin.org/headers',
        'headers': {'X-Probe': 'v={{session.token}}'},
        'extract': {'probe': r'$.headers.X-Probe'},
      },
    ], allowedHosts: hosts);
    expect(result['session'], {'_status': 200});
    expect((result['echo']! as Map)['probe'], 'v=B');
  });

  testWidgets('hosts outside the allowlist are refused, redirects too', (
    _,
  ) async {
    await expectLater(
      client.runSteps(accountB, const [
        {'id': 'x', 'type': 'fetchJson', 'url': 'https://example.com/'},
      ], allowedHosts: hosts),
      throwsCode('hostNotAllowed'),
    );
    await expectLater(
      client.runSteps(accountB, const [
        {
          'id': 'r',
          'type': 'navigate',
          'url': 'https://httpbin.org/redirect-to?url=https%3A%2F%2Fexample.com%2F',
        },
      ], allowedHosts: hosts),
      throwsCode('hostNotAllowed'),
    );
    await expectLater(
      client.runSteps(accountB, const [
        {'id': 'h', 'type': 'navigate', 'url': 'http://httpbin.org/get'},
      ], allowedHosts: hosts),
      throwsCode('hostNotAllowed'),
    );
  });

  testWidgets('fetchJson never follows redirects', (_) async {
    await client.clear(accountA);
    await client.runSteps(accountA, const [
      {
        'id': 'set',
        'type': 'navigate',
        'url': 'https://httpbin.org/cookies/set?acct=A',
      },
    ], allowedHosts: hosts);

    // Allowed host → 302 → host outside the allowlist: refused before the
    // second hop, so the templated header never leaves the allowlist.
    await expectLater(
      client.runSteps(accountA, const [
        {
          'id': 's',
          'type': 'fetchJson',
          'url': 'https://httpbin.org/cookies',
          'extract': {'token': r'$.cookies.acct'},
          'sensitive': ['token'],
        },
        {
          'id': 'r',
          'type': 'fetchJson',
          'url': 'https://httpbin.org/redirect-to?url=https%3A%2F%2Fexample.com%2F',
          'headers': {'Authorization': 'Bearer {{s.token}}'},
        },
      ], allowedHosts: hosts),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'needsLogin')
            .having((e) => (e.details as Map)['redirect'], 'redirect', true),
      ),
    );

    // Proof that the redirect target receives no request: the target here
    // would set a cookie if it were ever requested.
    await expectLater(
      client.runSteps(accountA, const [
        {
          'id': 'r',
          'type': 'fetchJson',
          'url': 'https://httpbin.org/redirect-to?url=%2Fcookies%2Fset%3Fprobe%3D1',
        },
      ], allowedHosts: hosts),
      throwsCode('needsLogin'),
    );
    final cookies = await client.runSteps(accountA, const [
      {
        'id': 'c',
        'type': 'fetchJson',
        'url': 'https://httpbin.org/cookies',
        'extract': {'all': r'$.cookies'},
      },
    ], allowedHosts: hosts);
    expect((cookies['c']! as Map)['all'], {'acct': 'A'});
  });

  testWidgets('extract cannot pull sensitive values out with \$ or *', (
    _,
  ) async {
    final result = await client.runSteps(accountA, const [
      {
        'id': 's',
        'type': 'fetchJson',
        'url': 'https://httpbin.org/cookies',
        'extract': {'token': r'$.cookies.acct', 'all': r'$.cookies'},
        'sensitive': ['token'],
      },
      {
        'id': 'x',
        'type': 'extract',
        'from': 's',
        'extract': {'root': r'$', 'star': r'$.*', 'tok': r'$.token'},
      },
    ], allowedHosts: hosts);
    final x = result['x']! as Map;
    expect((x['root'] as Map).containsKey('token'), isFalse);
    expect(x['star'], isNull);
    expect(x.containsKey('tok'), isFalse); // explicit → sensitive, hidden
    expect(result.toString(), isNot(contains("'A'")));
  });

  testWidgets('malformed extract is rejected', (_) async {
    await expectLater(
      client.runSteps(accountA, const [
        {
          'id': 'c',
          'type': 'fetchJson',
          'url': 'https://httpbin.org/cookies',
          'extract': ['oops'],
        },
      ], allowedHosts: hosts),
      throwsCode('invalidSteps'),
    );
    await expectLater(
      client.runSteps(accountA, const [
        {
          'id': 'c',
          'type': 'fetchJson',
          'url': 'https://httpbin.org/cookies',
          'extract': {'n': 1},
        },
      ], allowedHosts: hosts),
      throwsCode('invalidSteps'),
    );
  });

  testWidgets('HTTP errors map to needsLogin / httpError / notJson', (_) async {
    Future<void> step(String url) => client.runSteps(accountB, [
      {'id': 's', 'type': 'fetchJson', 'url': url},
    ], allowedHosts: hosts);
    await expectLater(
      step('https://httpbin.org/status/401'),
      throwsCode('needsLogin'),
    );
    await expectLater(
      step('https://httpbin.org/status/500'),
      throwsCode('httpError'),
    );
    await expectLater(step('https://httpbin.org/html'), throwsCode('notJson'));
  });

  testWidgets('domText with regex, extract step, waitFor', (_) async {
    final result = await client.runSteps(accountB, const [
      {
        'id': 'page',
        'type': 'navigate',
        'url': 'https://httpbin.org/html',
        'waitFor': {'selector': 'h1'},
      },
      {
        'id': 'title',
        'type': 'domText',
        'selector': 'h1',
        'regex': r'Herman (\w+)',
      },
      {
        'id': 'json',
        'type': 'fetchJson',
        'url': 'https://httpbin.org/json',
        'extract': {'slides': r'$.slideshow.slides'},
      },
      {
        'id': 'first',
        'type': 'extract',
        'from': 'json',
        'extract': {'title': r'$.slides[0].title'},
      },
    ], allowedHosts: hosts);
    expect(result['title'], {'text': 'Melville'});
    expect(result['first'], {'title': 'Wake up to WonderWidgets!'});
  });

  testWidgets('bad input is rejected', (_) async {
    await expectLater(
      client.runSteps('not-a-uuid', const [], allowedHosts: hosts),
      throwsCode('invalidSessionKey'),
    );
    await expectLater(
      client.runSteps(accountB, const [
        {'id': 'x', 'type': 'eval', 'js': 'alert(1)'},
      ], allowedHosts: hosts),
      throwsCode('unsupportedStep'),
    );
    await expectLater(
      client.runSteps(accountB, const [
        {
          'id': 'x',
          'type': 'fetchJson',
          'url': 'https://httpbin.org/get?t={{missing.value}}',
        },
      ], allowedHosts: hosts),
      throwsCode('templateError'),
    );
  });

  testWidgets('login view loads and reports URL changes', (tester) async {
    final urls = <Uri>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SessionWebView(
          sessionKey: accountB,
          initialUrl: Uri.parse('https://httpbin.org/get'),
          allowedHosts: hosts,
          onUrlChanged: urls.add,
        ),
      ),
    );
    for (var i = 0; i < 100 && urls.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(urls.first.host, 'httpbin.org');
    // While the view is open its session cannot be cleared.
    await expectLater(client.clear(accountB), throwsCode('sessionInUse'));
    await tester.pumpWidget(const SizedBox());
  });
}
