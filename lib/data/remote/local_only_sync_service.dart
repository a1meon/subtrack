import '../repositories/sync_auth_exception.dart';
import '../repositories/sync_service.dart';
import '../repositories/sync_state.dart';

/// Local-only placeholder [SyncService] used when `SUBTRACK_FAKE_DATA=false`
/// before B3 (real Supabase SyncEngine) lands (docs/architecture.md §16.12).
class LocalOnlySyncService implements SyncService {
  const LocalOnlySyncService();

  @override
  Stream<SyncState> watchState() =>
      Stream<SyncState>.value(const SyncState.notConfigured());

  @override
  Future<void> sendOtp(String email) async {
    throw const SyncAuthException(SyncAuthErrorKind.notConfigured);
  }

  @override
  Future<void> verifyOtp(String email, String code) async {
    throw const SyncAuthException(SyncAuthErrorKind.notConfigured);
  }

  @override
  Future<void> completeAuthCallback(String rawUrl, {String? email}) async {
    throw const SyncAuthException(SyncAuthErrorKind.notConfigured);
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<void> syncNow() async {}
}
