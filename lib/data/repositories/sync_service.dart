import 'sync_state.dart';

/// docs/architecture.md §13.
abstract interface class SyncService {
  Stream<SyncState>
  watchState(); // signedOut | idle | syncing | error(msg) | cloudUnavailable
  Future<void> sendOtp(String email);
  Future<void> verifyOtp(String email, String code);
  Future<void> signOut();
  Future<void> syncNow();
}
