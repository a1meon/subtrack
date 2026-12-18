import 'sync_auth_exception.dart';
import 'sync_state.dart';

/// Cloud sync & email OTP authentication service (docs/architecture.md §13, §16.12).
abstract interface class SyncService {
  /// Emits the current [SyncState] and subsequent transitions:
  /// `notConfigured | signedOut | idle | syncing | offline | error | cloudUnavailable`.
  Stream<SyncState> watchState();

  /// Sends a 6-digit OTP to [email]. Throws [SyncAuthException] on failure.
  Future<void> sendOtp(String email);

  /// Verifies the 6-digit [code] for [email] and signs in.
  /// Throws [SyncAuthException] on failure.
  Future<void> verifyOtp(String email, String code);

  /// Completes sign-in from an email confirmation URL (either a native
  /// `subtrack://auth-callback` deep link or a pasted `localhost:3000` /
  /// Supabase verify URL). Throws [SyncAuthException] on failure.
  Future<void> completeAuthCallback(String rawUrl, {String? email});

  /// Signs out of cloud sync without deleting local data or platform logins.
  /// Must complete local sign-out without throwing even if offline.
  Future<void> signOut();

  /// Triggers an immediate sync when signed in. Does not throw; failures are
  /// surfaced through [watchState] (`error`, `offline`, or `cloudUnavailable`).
  Future<void> syncNow();
}
