import 'dart:async';

import '../sync_service.dart';
import '../sync_state.dart';

/// Fake [SyncService]: any 6-digit code signs in; nothing is uploaded.
class InMemorySyncService implements SyncService {
  SyncState _state = const SyncState.signedOut();
  final StreamController<SyncState> _states =
      StreamController<SyncState>.broadcast();

  @override
  Stream<SyncState> watchState() async* {
    yield _state;
    yield* _states.stream;
  }

  void _set(SyncState state) {
    _state = state;
    _states.add(state);
  }

  @override
  Future<void> sendOtp(String email) async {}

  @override
  Future<void> verifyOtp(String email, String code) async {
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      throw ArgumentError.value(code, 'code', 'expected 6 digits');
    }
    _set(const SyncState.idle());
  }

  @override
  Future<void> signOut() async => _set(const SyncState.signedOut());

  @override
  Future<void> syncNow() async {
    if (_state is SyncSignedOut) return;
    _set(const SyncState.syncing());
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _set(const SyncState.idle());
  }
}
