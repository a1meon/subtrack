import 'package:flutter_test/flutter_test.dart';
import 'package:session_webview/session_webview.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_credential_vault.dart';
import 'package:subtrack/domain/services/clock.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reader/login_autofill_bridge.dart';

class _FakeClock implements Clock {
  _FakeClock(this.current);
  DateTime current;

  @override
  DateTime now() => current;

  @override
  LocalDate today() => LocalDate(current.year, current.month, current.day);
}

class _FakeSessionWebViewClient extends SessionWebViewClient {
  final fills =
      <({int viewId, String origin, String username, String password})>[];
  bool nextFillResult = true;

  @override
  Future<bool> fillCredential({
    required int viewId,
    required String expectedOrigin,
    required String username,
    required String password,
  }) async {
    fills.add((
      viewId: viewId,
      origin: expectedOrigin,
      username: username,
      password: password,
    ));
    return nextFillResult;
  }
}

void main() {
  late _FakeSessionWebViewClient fakeClient;
  late InMemoryCredentialVault vault;

  setUp(() {
    fakeClient = _FakeSessionWebViewClient();
    vault = InMemoryCredentialVault(
      clock: _FakeClock(DateTime.utc(2026, 12, 17, 10, 0)),
    );
  });

  test('onLoginFormDetected auto-fills matching credential once per origin and emits redacted events', () async {
    const secretPw = 'TopSecretPassword#42';
    await vault.saveOrUpdate(
      origin: 'https://auth.openai.com',
      username: 'alice@example.com',
      password: secretPw,
      accountId: 'acc-1',
    );

    final bridge = LoginAutofillBridge(
      vault: vault,
      client: fakeClient,
      accountId: 'acc-1',
    );
    final events = <LoginAutofillEvent>[];
    final sub = bridge.events.listen(events.add);

    bridge.attachView(7);
    final firstFill = await bridge.handleLoginFormDetected(
      'https://auth.openai.com',
      true,
    );
    // Repeated DOM detection on the same page must not re-overwrite user input.
    final secondFill = await bridge.handleLoginFormDetected(
      'https://auth.openai.com',
      true,
    );
    await Future<void>.delayed(Duration.zero);

    expect(firstFill, isTrue);
    expect(secondFill, isFalse);
    expect(fakeClient.fills, hasLength(1));
    expect(fakeClient.fills.single.viewId, 7);
    expect(fakeClient.fills.single.origin, 'https://auth.openai.com');
    expect(fakeClient.fills.single.username, 'alice@example.com');
    expect(fakeClient.fills.single.password, secretPw);

    expect(events.whereType<LoginFormCredentialsEvent>(), hasLength(2));
    expect(events.whereType<CredentialAutoFilledEvent>(), hasLength(1));
    for (final e in events) {
      expect(e.toString(), isNot(contains(secretPw)));
    }

    await sub.cancel();
    await bridge.dispose();
  });

  test('fillSavedCredential supports multi-account switching and blocks cross-origin fill', () async {
    final a = await vault.saveOrUpdate(
      origin: 'https://auth.openai.com',
      username: 'a@example.com',
      password: 'pwA',
      accountId: 'acc-a',
    );
    final b = await vault.saveOrUpdate(
      origin: 'https://auth.openai.com',
      username: 'b@example.com',
      password: 'pwB',
      accountId: 'acc-b',
    );

    // Unbound account with 2 same-origin credentials -> does NOT auto-fill blindly.
    final bridge = LoginAutofillBridge(
      vault: vault,
      client: fakeClient,
      accountId: 'acc-c',
    );
    bridge.attachView(9);
    expect(
      await bridge.handleLoginFormDetected('https://auth.openai.com', true),
      isFalse,
    );
    expect(fakeClient.fills, isEmpty);

    // Explicit switch to B succeeds on matching origin.
    expect(await bridge.fillSavedCredential(b.id), isTrue);
    expect(fakeClient.fills.single.username, 'b@example.com');
    expect(fakeClient.fills.single.password, 'pwB');

    // Navigating to a different origin prevents cross-origin fill of A.
    bridge.handleUrlChanged(Uri.parse('https://evil.example.com/login'));
    expect(await bridge.fillSavedCredential(a.id), isFalse);
    expect(fakeClient.fills, hasLength(1));

    await bridge.dispose();
  });

  test('onCredentialSubmitted auto-saves when enabled and skips when Keychain unavailable', () async {
    final bridge = LoginAutofillBridge(
      vault: vault,
      client: fakeClient,
      accountId: 'acc-1',
    );
    final events = <LoginAutofillEvent>[];
    final sub = bridge.events.listen(events.add);

    final saved = await bridge.handleCredentialSubmitted(
      'https://auth.openai.com',
      'alice@example.com',
      'my-password',
    );
    await Future<void>.delayed(Duration.zero);

    expect(saved, isNotNull);
    expect(saved!.origin, 'https://auth.openai.com');
    expect(saved.accountId, 'acc-1');
    expect(events.whereType<CredentialSavedEvent>(), hasLength(1));
    expect(events.single.toString(), isNot(contains('my-password')));

    // When Keychain is unavailable, submission must not throw or save.
    vault.available = false;
    final skipped = await bridge.handleCredentialSubmitted(
      'https://claude.ai',
      'bob@example.com',
      'other-pw',
    );
    expect(skipped, isNull);

    await sub.cancel();
    await bridge.dispose();
  });

  test(
    'staged draft mode keeps draft in memory until commit and wipes on dispose',
    () async {
      final bridge = LoginAutofillBridge(
        vault: vault,
        client: fakeClient,
        accountId: 'acc-1',
        autoSaveOnSubmit: false,
      );
      final events = <LoginAutofillEvent>[];
      final sub = bridge.events.listen(events.add);

      await bridge.handleCredentialSubmitted(
        'https://auth.openai.com',
        'alice@example.com',
        'draft-secret',
      );
      await Future<void>.delayed(Duration.zero);

      expect(bridge.hasPendingDraft, isTrue);
      expect(await vault.listAll(), isEmpty);
      expect(events.whereType<CredentialDraftCapturedEvent>(), hasLength(1));
      expect(events.single.toString(), isNot(contains('draft-secret')));

      // Dispose wipes draft without persisting.
      await bridge.dispose();
      expect(bridge.hasPendingDraft, isFalse);
      expect(await vault.listAll(), isEmpty);
      await sub.cancel();

      // Commit persists staged draft and wipes it afterward.
      final bridge2 = LoginAutofillBridge(
        vault: vault,
        client: fakeClient,
        accountId: 'acc-1',
        autoSaveOnSubmit: false,
      );
      await bridge2.handleCredentialSubmitted(
        'https://auth.openai.com',
        'alice@example.com',
        'committed-secret',
      );
      final committed = await bridge2.commitPendingDraft();
      expect(committed?.username, 'alice@example.com');
      expect(bridge2.hasPendingDraft, isFalse);
      expect(
        (await vault.readById(
          committed!.id,
          expectedOrigin: 'https://auth.openai.com',
        ))?.password,
        'committed-secret',
      );
      await bridge2.dispose();
    },
  );

  test('onBlockedThirdPartyAuth emits BlockedThirdPartyAuthEvent', () async {
    final bridge = LoginAutofillBridge(vault: vault, client: fakeClient);
    final events = <LoginAutofillEvent>[];
    final sub = bridge.events.listen(events.add);

    bridge.handleBlockedThirdPartyAuth('accounts.google.com');
    await Future<void>.delayed(Duration.zero);

    expect(events, hasLength(1));
    expect(
      (events.single as BlockedThirdPartyAuthEvent).providerHost,
      'accounts.google.com',
    );
    await sub.cancel();
    await bridge.dispose();
  });
}
