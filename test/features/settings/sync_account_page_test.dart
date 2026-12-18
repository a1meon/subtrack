import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/remote/local_only_sync_service.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_sync_service.dart';
import 'package:subtrack/data/repositories/sync_auth_exception.dart';
import 'package:subtrack/data/repositories/sync_service.dart';
import 'package:subtrack/data/repositories/sync_state.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/features/settings/view/sync_account_page.dart';

import '../../helpers/pump_app.dart';

class _ControlledSyncService implements SyncService {
  _ControlledSyncService(this._state);

  SyncState _state;
  final _controller = StreamController<SyncState>.broadcast();
  Completer<void>? sendCompleter;
  Completer<void>? verifyCompleter;
  Object? nextSendError;
  Object? nextVerifyError;
  int sendCalls = 0;
  int verifyCalls = 0;
  int syncCalls = 0;
  int signOutCalls = 0;

  @override
  Stream<SyncState> watchState() async* {
    yield _state;
    yield* _controller.stream;
  }

  void emit(SyncState next) {
    _state = next;
    _controller.add(next);
  }

  @override
  Future<void> sendOtp(String email) async {
    sendCalls++;
    final completer = sendCompleter;
    if (completer != null) {
      await completer.future;
    }
    final err = nextSendError;
    if (err != null) throw err;
  }

  @override
  Future<void> verifyOtp(String email, String code) async {
    verifyCalls++;
    final completer = verifyCompleter;
    if (completer != null) {
      await completer.future;
    }
    final err = nextVerifyError;
    if (err != null) throw err;
    emit(SyncState.idle(email: email, lastSyncedAt: testNow));
  }

  @override
  Future<void> completeAuthCallback(String rawUrl, {String? email}) async {
    verifyCalls++;
    final completer = verifyCompleter;
    if (completer != null) {
      await completer.future;
    }
    final err = nextVerifyError;
    if (err != null) throw err;
    emit(
      SyncState.idle(
        email: email ?? 'callback@example.com',
        lastSyncedAt: testNow,
      ),
    );
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    emit(const SyncState.signedOut());
  }

  @override
  Future<void> syncNow() async {
    syncCalls++;
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  group('SyncAccountPage — notConfigured', () {
    testWidgets('shows local-only notice without login form', (tester) async {
      await pumpApp(
        tester,
        location: '/settings/sync',
        overrides: [
          syncServiceProvider.overrideWithValue(const LocalOnlySyncService()),
        ],
      );
      expect(find.text('仅本地模式'), findsOneWidget);
      expect(find.byKey(const ValueKey('sync_email_field')), findsNothing);
    });
  });

  group('SyncAccountPage — OTP login flow and states', () {
    testWidgets('validates email, sends OTP with cooldown, and signs in', (
      tester,
    ) async {
      final service = InMemorySyncService(
        clock: FixedClock(testNow),
        latency: Duration.zero,
        expectedCode: '123456',
      );
      addTearDown(service.dispose);

      await pumpApp(
        tester,
        location: '/settings/sync',
        overrides: [syncServiceProvider.overrideWithValue(service)],
      );

      expect(find.byKey(const ValueKey('sync_email_field')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sync_send_otp_button')),
        findsOneWidget,
      );

      // Empty email validation.
      await tester.tap(find.byKey(const ValueKey('sync_send_otp_button')));
      await tester.pump();
      expect(find.text('请输入邮箱地址'), findsOneWidget);

      // Invalid email validation.
      await tester.enterText(
        find.byKey(const ValueKey('sync_email_field')),
        'not-an-email',
      );
      await tester.tap(find.byKey(const ValueKey('sync_send_otp_button')));
      await tester.pump();
      expect(find.text('请输入有效的邮箱地址'), findsOneWidget);

      // Valid email sends OTP and moves to OTP step with 60s countdown.
      await tester.enterText(
        find.byKey(const ValueKey('sync_email_field')),
        'alice@example.com',
      );
      await tester.tap(find.byKey(const ValueKey('sync_send_otp_button')));
      await tester.pump();
      expect(find.byKey(const ValueKey('sync_otp_field')), findsOneWidget);
      expect(find.text('60 秒后重发'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('59 秒后重发'), findsOneWidget);

      // Change email returns to step 1.
      await tester.tap(find.byKey(const ValueKey('sync_change_email_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sync_email_field')), findsOneWidget);

      // Re-send and test wrong OTP.
      await tester.tap(find.byKey(const ValueKey('sync_send_otp_button')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('sync_otp_field')),
        '999999',
      );
      await tester.tap(find.byKey(const ValueKey('sync_verify_otp_button')));
      await tester.pump();
      expect(find.text('验证码不正确或已过期，请核对后重试或重新发送。'), findsOneWidget);

      // Enter valid OTP and sign in.
      await tester.enterText(
        find.byKey(const ValueKey('sync_otp_field')),
        '123456',
      );
      await tester.tap(find.byKey(const ValueKey('sync_verify_otp_button')));
      await tester.pumpAndSettle();
      expect(find.text('已同步'), findsWidgets);
      expect(find.text('alice@example.com'), findsOneWidget);
      expect(find.text('刚刚'), findsOneWidget);
    });

    testWidgets('shows loading indicator while sending and verifying OTP', (
      tester,
    ) async {
      final service = _ControlledSyncService(const SyncState.signedOut());
      addTearDown(service.dispose);
      service.sendCompleter = Completer<void>();

      await pumpApp(
        tester,
        location: '/settings/sync',
        overrides: [syncServiceProvider.overrideWithValue(service)],
      );

      await tester.enterText(
        find.byKey(const ValueKey('sync_email_field')),
        'bob@example.com',
      );
      await tester.tap(find.byKey(const ValueKey('sync_send_otp_button')));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      service.sendCompleter!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sync_otp_field')), findsOneWidget);

      service.verifyCompleter = Completer<void>();
      await tester.enterText(
        find.byKey(const ValueKey('sync_otp_field')),
        '123456',
      );
      await tester.tap(find.byKey(const ValueKey('sync_verify_otp_button')));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      service.verifyCompleter!.complete();
      await tester.pumpAndSettle();
      expect(find.text('bob@example.com'), findsOneWidget);
    });

    testWidgets(
      'handles rateLimited, network failure with retry, and hides raw unknown errors',
      (tester) async {
        final service = _ControlledSyncService(const SyncState.signedOut());
        addTearDown(service.dispose);

        await pumpApp(
          tester,
          location: '/settings/sync',
          overrides: [syncServiceProvider.overrideWithValue(service)],
        );

        await tester.enterText(
          find.byKey(const ValueKey('sync_email_field')),
          'alice@example.com',
        );

        // Rate limited with retryAfter (starts cooldown without nested setState).
        service.nextSendError = const SyncAuthException(
          SyncAuthErrorKind.rateLimited,
          retryAfter: Duration(seconds: 45),
        );
        await tester.tap(find.byKey(const ValueKey('sync_send_otp_button')));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('发送过于频繁，请 45 秒后再试。'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);

        // Network failure with retry succeeds on retry.
        service.nextSendError = const SyncAuthException(
          SyncAuthErrorKind.network,
        );
        await tester.tap(find.byKey(const ValueKey('sync_send_otp_button')));
        await tester.pumpAndSettle();
        expect(find.text('网络连接失败，请检查网络后重试。'), findsOneWidget);
        expect(find.text('重试 ›'), findsOneWidget);

        service.nextSendError = null;
        await tester.tap(find.text('重试 ›'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('sync_otp_field')), findsOneWidget);

        // Unexpected non-SyncAuthException must show generic copy, never raw error.
        service.nextVerifyError = StateError('SECRET_TOKEN_LEAK');
        await tester.enterText(
          find.byKey(const ValueKey('sync_otp_field')),
          '123456',
        );
        await tester.tap(find.byKey(const ValueKey('sync_verify_otp_button')));
        await tester.pumpAndSettle();
        expect(find.text('操作未能完成，请稍后重试。'), findsOneWidget);
        expect(find.textContaining('SECRET_TOKEN_LEAK'), findsNothing);
      },
    );
  });

  group('SyncAccountPage — signed-in sync states & sign-out', () {
    testWidgets(
      'renders syncing, offline, cloudUnavailable, error with retry',
      (tester) async {
        final lastSync = DateTime(2026, 12, 17, 8, 15);
        final service = InMemorySyncService(
          clock: FixedClock(testNow),
          latency: Duration.zero,
          initialState: SyncState.idle(
            email: 'alice@example.com',
            lastSyncedAt: lastSync,
          ),
        );
        addTearDown(service.dispose);

        await pumpApp(
          tester,
          location: '/settings/sync',
          overrides: [syncServiceProvider.overrideWithValue(service)],
        );

        expect(find.text('已同步'), findsWidgets);
        expect(find.text('今天 08:15'), findsOneWidget);

        service.emitState(
          SyncState.syncing(email: 'alice@example.com', lastSyncedAt: lastSync),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('正在同步…'), findsWidgets);
        expect(find.byType(CircularProgressIndicator), findsWidgets);

        service.emitState(
          SyncState.offline(email: 'alice@example.com', lastSyncedAt: lastSync),
        );
        await tester.pumpAndSettle();
        expect(find.text('离线'), findsWidgets);
        expect(find.text('重新尝试'), findsOneWidget);

        service.emitState(
          SyncState.cloudUnavailable(
            email: 'alice@example.com',
            lastSyncedAt: lastSync,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('云端暂时不可用'), findsWidgets);
        expect(find.text('重试连接'), findsOneWidget);

        service.emitState(
          SyncState.error(
            email: 'alice@example.com',
            message: '服务器暂时繁忙',
            lastSyncedAt: lastSync,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('同步失败'), findsWidgets);
        expect(find.text('服务器暂时繁忙'), findsOneWidget);
        expect(find.text('重试同步'), findsOneWidget);

        // Tapping retry recovers to synced with updated timestamp.
        await tester.tap(find.text('重试同步'));
        await tester.pumpAndSettle();
        expect(find.text('已同步'), findsWidgets);
        expect(find.text('刚刚'), findsOneWidget);
      },
    );

    testWidgets(
      'SyncError with empty or blank message falls back to default copy',
      (tester) async {
        final service = InMemorySyncService(
          clock: FixedClock(testNow),
          latency: Duration.zero,
          initialState: SyncState.error(
            email: 'alice@example.com',
            message: '   ',
            lastSyncedAt: testNow,
          ),
        );
        addTearDown(service.dispose);

        await pumpApp(
          tester,
          location: '/settings/sync',
          overrides: [syncServiceProvider.overrideWithValue(service)],
        );
        expect(find.text('同步失败，请稍后重试'), findsOneWidget);

        service.emitState(
          SyncState.error(
            email: 'alice@example.com',
            message: '',
            lastSyncedAt: testNow,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('同步失败，请稍后重试'), findsOneWidget);
      },
    );

    testWidgets('sign-out requires confirmation with exact local-data copy', (
      tester,
    ) async {
      final service = InMemorySyncService(
        clock: FixedClock(testNow),
        latency: Duration.zero,
        initialState: SyncState.idle(
          email: 'alice@example.com',
          lastSyncedAt: testNow,
        ),
      );
      addTearDown(service.dispose);

      await pumpApp(
        tester,
        location: '/settings/sync',
        overrides: [syncServiceProvider.overrideWithValue(service)],
      );

      await tester.tap(find.byKey(const ValueKey('sync_sign_out_button')));
      await tester.pumpAndSettle();
      expect(find.text('退出云同步？'), findsOneWidget);
      expect(find.text(syncSignOutConfirmMessage), findsOneWidget);

      // Cancel keeps user signed in.
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('alice@example.com'), findsOneWidget);

      // Confirm signs out.
      await tester.tap(find.byKey(const ValueKey('sync_sign_out_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('退出登录').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sync_email_field')), findsOneWidget);
      expect(service.currentState, const SyncState.signedOut());
    });
  });

  group('SettingsPage & Home sync integration', () {
    testWidgets('SettingsPage navigates to sync page and shows error retry', (
      tester,
    ) async {
      final service = InMemorySyncService(
        clock: FixedClock(testNow),
        latency: Duration.zero,
        initialState: SyncState.error(
          email: 'alice@example.com',
          message: '网络中断',
          lastSyncedAt: DateTime(2026, 12, 17, 9, 15),
        ),
      );
      addTearDown(service.dispose);

      await pumpApp(
        tester,
        location: '/settings',
        overrides: [syncServiceProvider.overrideWithValue(service)],
      );

      expect(find.text('云同步'), findsOneWidget);
      expect(find.text('同步失败'), findsOneWidget);

      await tester.tap(find.text('云同步'));
      await tester.pumpAndSettle();
      expect(find.byType(SyncAccountPage), findsOneWidget);
      expect(find.text('alice@example.com'), findsOneWidget);
      expect(find.text('重试同步'), findsOneWidget);

      await tester.tap(find.text('重试同步'));
      await tester.pumpAndSettle();
      expect(find.text('已同步'), findsWidgets);
    });

    testWidgets('Home displays offline banner and error retry banner', (
      tester,
    ) async {
      final service = InMemorySyncService(
        clock: FixedClock(testNow),
        latency: Duration.zero,
        initialState: SyncState.offline(
          email: 'alice@example.com',
          lastSyncedAt: DateTime(2026, 12, 17, 9, 0),
        ),
      );
      addTearDown(service.dispose);

      await pumpApp(
        tester,
        overrides: [syncServiceProvider.overrideWithValue(service)],
      );

      expect(find.text('离线 · 修改会在联网后同步'), findsOneWidget);
      expect(find.text('离线'), findsOneWidget);

      service.emitState(
        SyncState.error(
          email: 'alice@example.com',
          message: '鉴权失败',
          lastSyncedAt: DateTime(2026, 12, 17, 9, 0),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('同步失败：鉴权失败'), findsOneWidget);
      await tester.tap(find.text('重试 ›'));
      await tester.pumpAndSettle();
      expect(find.text('alice'), findsOneWidget);
    });

    testWidgets(
      'Home error banner falls back cleanly when SyncError.message is blank',
      (tester) async {
        final service = InMemorySyncService(
          clock: FixedClock(testNow),
          latency: Duration.zero,
          initialState: SyncState.error(
            email: 'alice@example.com',
            message: '   ',
            lastSyncedAt: DateTime(2026, 12, 17, 9, 0),
          ),
        );
        addTearDown(service.dispose);

        await pumpApp(
          tester,
          overrides: [syncServiceProvider.overrideWithValue(service)],
        );

        expect(find.text('同步失败，请稍后重试'), findsOneWidget);
        expect(find.textContaining('同步失败：'), findsNothing);
      },
    );
  });

  group('Responsive, dark theme, and text scale', () {
    testWidgets('Mac wide layout renders login and signed-in views cleanly', (
      tester,
    ) async {
      final service = InMemorySyncService(
        clock: FixedClock(testNow),
        latency: Duration.zero,
      );
      addTearDown(service.dispose);

      await pumpApp(
        tester,
        size: const Size(1180, 760),
        platform: TargetPlatform.macOS,
        location: '/settings/sync',
        overrides: [syncServiceProvider.overrideWithValue(service)],
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sync_email_field')), findsOneWidget);

      service.emitState(
        SyncState.idle(email: 'mac@example.com', lastSyncedAt: testNow),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('mac@example.com'), findsOneWidget);
      expect(find.text('立即同步'), findsOneWidget);
    });

    testWidgets('dark theme renders without error', (tester) async {
      await pumpApp(
        tester,
        brightness: Brightness.dark,
        location: '/settings/sync',
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sync_email_field')), findsOneWidget);
    });

    for (final scale in [1.35, 2.0]) {
      testWidgets('large text ×$scale does not overflow on sync and settings', (
        tester,
      ) async {
        final service = InMemorySyncService(
          clock: FixedClock(testNow),
          latency: Duration.zero,
          initialState: SyncState.idle(
            email: 'very.long.email.address@example.com',
            lastSyncedAt: DateTime(2026, 12, 15, 9, 12),
          ),
        );
        addTearDown(service.dispose);

        await pumpApp(
          tester,
          textScale: scale,
          location: '/settings',
          overrides: [syncServiceProvider.overrideWithValue(service)],
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('云同步'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
