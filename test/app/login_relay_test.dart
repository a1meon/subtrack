import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/app.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/login_relay.dart';
import 'package:subtrack/app/router.dart';
import 'package:subtrack/app/routes.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_sync_service.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';

import '../helpers/pump_app.dart';

/// Asks for a redirect the way the real gateway does.
class _RelaySync extends InMemorySyncService {
  _RelaySync() : super(clock: FixedClock(testNow), latency: Duration.zero);
  late void Function() onSend;
  @override
  Future<void> sendOtp(String email) async {
    onSend();
    await super.sendOtp(email);
  }
}

void main() {
  const code = '0a1b2c3d-0a1b-2c3d-4e5f-0a1b2c3d4e5f';

  test('number matches the Edge Function', () {
    final request = LoginRelayRequest(
      id: '0123456789abcdef0123456789abcdef',
      startedAt: testNow,
    );
    // scripts/test_login_relay.mjs checks the same id.
    expect(request.number, '${1000 + 0x01234567 % 9000}');
    expect(LoginRelayRequest.fromJson(request.toJson())!.id, request.id);
    expect(LoginRelayRequest.fromJson(const {'id': 'x'}), isNull);
    expect(request.expired(testNow.add(const Duration(hours: 1))), isTrue);
  });

  testWidgets('a link opened on a phone signs this Mac in', (t) async {
    t.view.physicalSize = const Size(1180, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final sync = _RelaySync();
    addTearDown(sync.dispose);
    String? confirmed;
    var offline = true;
    final asked = <String>[];
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(FixedClock(testNow)),
        useFakeDataProvider.overrideWithValue(true),
        syncServiceProvider.overrideWithValue(sync),
        loginRelayEnabledProvider.overrideWithValue(true),
        loginRelayCollectorProvider.overrideWithValue((id) async {
          asked.add(id);
          if (offline) throw Exception('offline');
          return confirmed;
        }),
      ],
    );
    addTearDown(c.dispose);
    late String redirect;
    sync.onSend = () =>
        redirect = c.read(loginRelayProvider.notifier).newRedirect()!;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: SubTrackApp(
          router: createAppRouter(initialLocation: Routes.syncSettings),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('sync_email_field')),
      'me@example.com',
    );
    await t.tap(find.byKey(const ValueKey('sync_send_otp_button')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));

    final request = c.read(loginRelayProvider)!;
    expect(redirect, endsWith('/functions/v1/login-relay/${request.id}'));
    expect(find.text('等待确认 · 编号 ${request.number}'), findsOneWidget);

    // Offline, then not confirmed yet: keeps waiting.
    await t.pump(const Duration(seconds: 3));
    offline = false;
    await t.pump(const Duration(seconds: 3));
    expect(asked, [request.id, request.id]);
    expect(sync.currentState.email, isNull);

    confirmed = code;
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(sync.currentState.email, isNotNull);
    expect(c.read(loginRelayProvider), isNull);
    expect(asked, hasLength(3));
    expect(
      await c
          .read(deviceSettingsStoreProvider)
          .watchJson('login_relay_request')
          .first,
      isNull,
    );
  });

  test('a restart keeps waiting for the last email', () async {
    ProviderContainer open(DateTime now) => ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(FixedClock(now)),
        useFakeDataProvider.overrideWithValue(true),
        loginRelayEnabledProvider.overrideWithValue(true),
        loginRelayCollectorProvider.overrideWithValue((_) async => null),
      ],
    );
    final saved = LoginRelayRequest(id: 'a' * 32, startedAt: testNow).toJson();
    for (final (minutes, kept) in [(20, true), (61, false)]) {
      final c = open(testNow.add(Duration(minutes: minutes)));
      await c
          .read(deviceSettingsStoreProvider)
          .putJson('login_relay_request', saved);
      c.read(loginRelayProvider);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.read(loginRelayProvider)?.id, kept ? 'a' * 32 : null);
      c.dispose();
    }
  });
}
