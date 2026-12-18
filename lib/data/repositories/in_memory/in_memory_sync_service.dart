import 'dart:async';

import '../../../domain/services/clock.dart';
import '../../../domain/services/system_clock.dart';
import '../../remote/auth_callback_link.dart';
import '../sync_auth_exception.dart';
import '../sync_service.dart';
import '../sync_state.dart';

/// Outcome produced by [InMemorySyncService.syncNow] when signed in.
enum FakeSyncOutcome { ok, offline, error, cloudUnavailable }

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final _otpPattern = RegExp(r'^\d{6}$');

/// Fake [SyncService] used only when `SUBTRACK_FAKE_DATA=true` and in tests.
///
/// Simulates email OTP sign-in, sync states, errors, offline/unavailable
/// conditions, and sign-out without touching network or Supabase.
class InMemorySyncService implements SyncService {
  InMemorySyncService({
    this.clock = const SystemClock(),
    SyncState initialState = const SyncState.signedOut(),
    this.latency = const Duration(milliseconds: 300),
    this.syncOutcome = FakeSyncOutcome.ok,
    this.syncErrorMessage = '同步失败，请稍后重试',
    this.expectedCode,
    this.sendOtpError,
    this.verifyOtpError,
  }) : _state = initialState;

  final Clock clock;

  /// Simulated async delay for [sendOtp], [verifyOtp], and [syncNow].
  Duration latency;

  /// Next outcome emitted by [syncNow].
  FakeSyncOutcome syncOutcome;

  /// Error message used when [syncOutcome] is [FakeSyncOutcome.error].
  String syncErrorMessage;

  /// When set, [verifyOtp] accepts only this 6-digit code; otherwise any 6
  /// digits succeed.
  String? expectedCode;

  /// When set, [sendOtp] throws this exception instead of succeeding.
  SyncAuthException? sendOtpError;

  /// When set, [verifyOtp] throws this exception instead of succeeding.
  SyncAuthException? verifyOtpError;

  SyncState _state;
  bool _disposed = false;
  final StreamController<SyncState> _states =
      StreamController<SyncState>.broadcast();

  /// Current state snapshot (useful in tests).
  SyncState get currentState => _state;

  /// Directly transitions the fake service to [state] (useful in tests).
  void emitState(SyncState state) => _set(state);

  @override
  Stream<SyncState> watchState() {
    late StreamController<SyncState> controller;
    StreamSubscription<SyncState>? sub;
    controller = StreamController<SyncState>(
      onListen: () {
        controller.add(_state);
        if (_disposed) {
          unawaited(controller.close());
          return;
        }
        sub = _states.stream.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  void _set(SyncState state) {
    if (_disposed) return;
    _state = state;
    _states.add(state);
  }

  Future<void> _delay() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  @override
  Future<void> sendOtp(String email) async {
    if (_state is SyncNotConfigured) {
      throw const SyncAuthException(SyncAuthErrorKind.notConfigured);
    }
    final normalized = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(normalized)) {
      throw const SyncAuthException(SyncAuthErrorKind.invalidEmail);
    }
    await _delay();
    final err = sendOtpError;
    if (err != null) throw err;
  }

  @override
  Future<void> verifyOtp(String email, String code) async {
    if (_state is SyncNotConfigured) {
      throw const SyncAuthException(SyncAuthErrorKind.notConfigured);
    }
    final normalizedEmail = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(normalizedEmail)) {
      throw const SyncAuthException(SyncAuthErrorKind.invalidEmail);
    }
    await _delay();
    final err = verifyOtpError;
    if (err != null) throw err;
    final normalizedCode = code.replaceAll(RegExp(r'[\s\-]'), '').trim();
    if (!_otpPattern.hasMatch(normalizedCode) ||
        (expectedCode != null && normalizedCode != expectedCode)) {
      throw const SyncAuthException(SyncAuthErrorKind.invalidOrExpiredOtp);
    }
    _set(SyncState.idle(email: normalizedEmail, lastSyncedAt: clock.now()));
  }

  @override
  Future<void> completeAuthCallback(String rawUrl, {String? email}) async {
    if (_state is SyncNotConfigured) {
      throw const SyncAuthException(SyncAuthErrorKind.notConfigured);
    }
    await _delay();
    final err = verifyOtpError;
    if (err != null) throw err;
    final parsed = parseAuthCallbackLink(rawUrl);
    if (parsed == null || parsed.hasError || !parsed.hasAuthPayload) {
      throw const SyncAuthException(SyncAuthErrorKind.invalidOrExpiredOtp);
    }
    final resolvedEmail = (email?.trim().isNotEmpty ?? false)
        ? email!.trim().toLowerCase()
        : (parsed.email?.trim().isNotEmpty ?? false)
        ? parsed.email!.trim().toLowerCase()
        : 'user@subtrack.app';
    _set(SyncState.idle(email: resolvedEmail, lastSyncedAt: clock.now()));
  }

  @override
  Future<void> signOut() async {
    if (_state is SyncNotConfigured) return;
    _set(const SyncState.signedOut());
  }

  @override
  Future<void> syncNow() async {
    final email = _state.email;
    if (email == null) return;
    final previousSync = _state.lastSyncedAt;
    _set(SyncState.syncing(email: email, lastSyncedAt: previousSync));
    await _delay();
    if (_disposed || _state.email == null) return;
    switch (syncOutcome) {
      case FakeSyncOutcome.ok:
        _set(SyncState.idle(email: email, lastSyncedAt: clock.now()));
      case FakeSyncOutcome.offline:
        _set(SyncState.offline(email: email, lastSyncedAt: previousSync));
      case FakeSyncOutcome.error:
        _set(
          SyncState.error(
            email: email,
            message: syncErrorMessage,
            lastSyncedAt: previousSync,
          ),
        );
      case FakeSyncOutcome.cloudUnavailable:
        _set(
          SyncState.cloudUnavailable(email: email, lastSyncedAt: previousSync),
        );
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _states.close();
  }
}
