import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/data/local/platform_catalog_loader.dart';
import 'package:subtrack/features/reader/view/browser_login_actions.dart';
import 'package:subtrack/features/settings/view/mac_account_page.dart';
import 'package:subtrack/standalone/mac_email_auth.dart';

const email = 'tester@example.invalid';
const origin = 'https://fixture.invalid';
const verify = '$origin/auth/v1/verify';
const proof = 'not-a-real-confirmation-link';
AuthReply _confirmed([String address = email]) => {
  'user': <String, dynamic>{
    'id': 'fixture-only',
    'email': address,
    'aud': 'authenticated',
    'created_at': '2020-01-01T00:00:00Z',
  },
  'expires_in': 60,
  'access_token': 'test-only',
  'refresh_token': 'test-only',
  'token_type': 'bearer',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'official sign-in links are pinned, independent of WebView and custom data',
    () async {
      final all = await const PlatformCatalogLoader().load(rootBundle);
      var count = 0;
      for (final entry in all) {
        final p = entry.toPlatform();
        final dest = officialDestination(
          p.copyWith(
            supportsWebReader: false,
            homepageUrl: 'https://other.invalid/?token=test',
          ),
        );
        if (p.homepageUrl == null) {
          expect(dest, isNull);
          continue;
        }
        count++;
        expect(dest!.uri.host, Uri.parse(p.homepageUrl!).host);
        expect(dest.uri.scheme, 'https');
        expect(
          dest.uri.hasQuery ||
              dest.uri.hasFragment ||
              dest.uri.userInfo.isNotEmpty,
          isFalse,
        );
        expect(officialDestination(p.copyWith(isCustom: true)), isNull);
      }
      expect(count, 34);
    },
  );
  test('login is a single explicit request per step, existing accounts only', () async {
    final calls = <Uri>[];
    final bodies = <Map<String, Object>>[];
    final api = MacEmailApi(
      origin: origin,
      post: (url, body) async {
        calls.add(url);
        bodies.add(body);
        return _confirmed();
      },
    );
    expect(calls, isEmpty);
    final ticket = await api.requestCode(email);
    expect(bodies.single, {
      'email': email,
      'create_user': false,
      'code_challenge_method': 's256',
      'code_challenge': ticket.challenge,
    });
    expect(calls.single.queryParameters, {'redirect_to': accountCallback});
    expect(ticket.challenge.length, 43);
    expect(await api.verify(email, '123 456'), const Duration(seconds: 60));
    expect(bodies[1], {'email': email, 'type': 'email', 'token': '123456'});
    await api.verify(
      email,
      '$verify?type=magiclink&token=$proof&redirect_to=https://other.invalid/path',
    );
    expect(bodies.last, {'type': 'email', 'token_hash': proof});
    expect(calls.map((u) => u.toString()), [
      Uri.parse('$origin/auth/v1/otp')
          .replace(queryParameters: {'redirect_to': accountCallback})
          .toString(),
      verify,
      verify,
    ]);
  });
  test('reject wrong origin, recovery links, duplicate proofs, imported sessions and wrong email', () async {
    var calls = 0;
    final api = MacEmailApi(
      origin: origin,
      post: (url, body) async {
        calls++;
        return _confirmed('someone@example.invalid');
      },
    );
    for (final bad in [
      '',
      'https://other.invalid/auth/v1/verify?token=$proof&type=email',
      '$verify?token=$proof&type=recovery',
      '$verify?token=$proof&token_hash=$proof&type=magiclink',
      '$verify?token=$proof&type=email#access_token=no',
      'subtrack://auth-callback#refresh_token=fixture',
      'http://localhost:3000/#access_token=fixture',
      'https:invalid',
      'https://a@fixture.invalid/auth/v1/verify?token=$proof&type=email',
    ]) {
      await expectLater(api.verify(email, bad), throwsA(EmailProblem.invalid));
    }
    expect(calls, 0);
    await expectLater(
      api.verify(email, '123456'),
      throwsA(EmailProblem.expired),
    );
    expect(calls, 1);
    expect(
      () => MacLoginNetwork().createHttpClient(null),
      throwsA(isA<SocketException>()),
    );
  });
  testWidgets(
    'sign-in stays in memory until expiry, logout never starts sync',
    (t) async {
      final requests = <Uri>[];
      final api = MacEmailApi(
        origin: origin,
        post: (uri, body) async {
          requests.add(uri);
          if (body['token'] == '111111') throw EmailProblem.expired;
          return _confirmed();
        },
      );
      final c = ProviderContainer(
        overrides: [
          macEmailApiProvider.overrideWithValue(api),
          emailLinksProvider.overrideWithValue(const Stream.empty()),
        ],
      );
      addTearDown(c.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            theme: buildAppTheme(
              Brightness.light,
              platform: TargetPlatform.macOS,
            ),
            home: const MacAccountPage(),
          ),
        ),
      );
      Finder key(String id) => find.byKey(ValueKey(id));
      Future<void> submit() async {
        await t.tap(key('mac_email_submit'));
        await t.pumpAndSettle();
      }

      await t.enterText(key('mac_email_address'), email);
      expect(requests, isEmpty);
      await submit();
      expect(requests.single.path, '/auth/v1/otp');
      await t.enterText(key('mac_email_proof'), '111111');
      expect(requests.length, 1);
      await submit();
      expect(c.read(macAccountProvider), isNull);
      expect(find.textContaining('验证失败'), findsOneWidget);
      await t.enterText(key('mac_email_proof'), '123456');
      await submit();
      expect(c.read(macAccountProvider), email);
      expect(c.read(syncEngineProvider), isNull);
      expect(find.text('已登录'), findsOneWidget);
      expect(find.text('立即同步'), findsNothing);
      await t.tap(key('mac_email_logout'));
      await t.pumpAndSettle();
      expect(c.read(macAccountProvider), isNull);
      c
          .read(macAccountProvider.notifier)
          .authenticated(email, const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 2));
      expect(c.read(macAccountProvider), isNull);
      expect(requests.length, 3);
    },
  );

  testWidgets('callback needs an active local challenge and is single-use', (
    t,
  ) async {
    final links = StreamController<String>.broadcast();
    final requests = <Uri>[];
    final api = MacEmailApi(
      origin: origin,
      post: (uri, body) async {
        requests.add(uri);
        if (uri.path.endsWith('/token')) {
          expect(body.keys, unorderedEquals(['auth_code', 'code_verifier']));
          expect(uri.queryParameters, {'grant_type': 'pkce'});
        }
        return _confirmed();
      },
    );
    final c = ProviderContainer(
      overrides: [
        macEmailApiProvider.overrideWithValue(api),
        emailLinksProvider.overrideWithValue(links.stream),
      ],
    );
    addTearDown(c.dispose);
    addTearDown(links.close);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.dark, platform: TargetPlatform.iOS),
          home: const MacAccountPage(),
        ),
      ),
    );
    const code = '11111111-1111-4111-8111-111111111111';
    const link = '$accountCallback?code=$code';
    links.add(link);
    await t.pumpAndSettle();
    expect(requests, isEmpty);
    await t.enterText(find.byKey(const ValueKey('mac_email_address')), email);
    await t.tap(find.byKey(const ValueKey('mac_email_submit')));
    await t.pumpAndSettle();
    for (final bad in [
      'http://localhost/?code=$code',
      'subtrack://auth-callback?code=$code',
      '$link&code=other',
      '$link#access_token=other',
      '$accountCallback?code=bad',
      '${accountCallback}x?code=$code',
    ]) {
      links.add(bad);
    }
    await t.pumpAndSettle();
    expect(requests.length, 1);
    links
      ..add(link)
      ..add(link);
    await t.pumpAndSettle();
    expect(requests.map((u) => u.path), ['/auth/v1/otp', '/auth/v1/token']);
    expect(c.read(macAccountProvider), email);
    await t.tap(find.byKey(const ValueKey('mac_email_logout')));
    links.add(link);
    await t.pumpAndSettle();
    expect(c.read(macAccountProvider), isNull);
    expect(requests.length, 2);
    expect(c.read(syncEngineProvider), isNull);
  });
}
