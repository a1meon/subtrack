import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_state.freezed.dart';

/// Cloud sync state (§13): signedOut | idle | syncing | error(msg) |
/// cloudUnavailable (Supabase project paused, §5).
@freezed
sealed class SyncState with _$SyncState {
  const factory SyncState.signedOut() = SyncSignedOut;
  const factory SyncState.idle() = SyncIdle;
  const factory SyncState.syncing() = SyncSyncing;
  const factory SyncState.error(String message) = SyncError;
  const factory SyncState.cloudUnavailable() = SyncCloudUnavailable;
}
