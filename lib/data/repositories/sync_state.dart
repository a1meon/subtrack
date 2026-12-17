import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_state.freezed.dart';

/// Cloud sync state (docs/architecture.md §13, §16.12):
/// `notConfigured | signedOut | idle | syncing | offline | error | cloudUnavailable`.
@freezed
sealed class SyncState with _$SyncState {
  const SyncState._();

  /// No Supabase configuration is present; app runs strictly local-only.
  const factory SyncState.notConfigured() = SyncNotConfigured;

  /// Cloud sync is configured, user is not signed in.
  const factory SyncState.signedOut() = SyncSignedOut;

  /// Signed in and synced (or ready to sync).
  const factory SyncState.idle({
    required String email,
    DateTime? lastSyncedAt,
  }) = SyncIdle;

  /// Signed in and currently synchronizing with cloud.
  const factory SyncState.syncing({
    required String email,
    DateTime? lastSyncedAt,
  }) = SyncSyncing;

  /// Signed in, but the device currently has no network connection.
  const factory SyncState.offline({
    required String email,
    DateTime? lastSyncedAt,
  }) = SyncOffline;

  /// Signed in, and the last sync attempt failed.
  const factory SyncState.error({
    required String email,
    required String message,
    DateTime? lastSyncedAt,
  }) = SyncError;

  /// Signed in and online, but the Supabase project is paused/unavailable (§5).
  const factory SyncState.cloudUnavailable({
    required String email,
    DateTime? lastSyncedAt,
  }) = SyncCloudUnavailable;

  /// Signed-in email address, or `null` when [SyncNotConfigured] / [SyncSignedOut].
  String? get email => switch (this) {
    SyncNotConfigured() || SyncSignedOut() => null,
    SyncIdle(:final email) ||
    SyncSyncing(:final email) ||
    SyncOffline(:final email) ||
    SyncError(:final email) ||
    SyncCloudUnavailable(:final email) => email,
  };

  /// Timestamp of the last completed sync, or `null` if never synced or signed out.
  DateTime? get lastSyncedAt => switch (this) {
    SyncNotConfigured() || SyncSignedOut() => null,
    SyncIdle(:final lastSyncedAt) ||
    SyncSyncing(:final lastSyncedAt) ||
    SyncOffline(:final lastSyncedAt) ||
    SyncError(:final lastSyncedAt) ||
    SyncCloudUnavailable(:final lastSyncedAt) => lastSyncedAt,
  };
}
