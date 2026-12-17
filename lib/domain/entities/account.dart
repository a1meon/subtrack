import 'package:freezed_annotation/freezed_annotation.dart';

import 'read_status.dart';

part 'account.freezed.dart';

/// One of the user's accounts on a platform (docs/architecture.md §3.1).
///
/// Deliberately has no JSON serialisation: [sessionKey], [lastReadAt] and
/// [readStatus] are local only, and the sync layer must use an explicit
/// whitelist DTO (§5).
@freezed
abstract class Account with _$Account {
  const factory Account({
    /// uuid v4, generated on the client.
    required String id,

    /// null while signed out; backfilled on first Supabase sign-in (§3.1).
    String? userId,
    required String platformId,

    /// Display name, e.g. "工作号"; unique within a platform.
    required String label,

    /// Synced note; must never contain passwords.
    String? note,

    /// Local WKWebsiteDataStore identifier (uuid). Never synced.
    required String sessionKey,

    /// Last successful read. Local only.
    DateTime? lastReadAt,

    /// Local only.
    @Default(ReadStatus.never) ReadStatus readStatus,

    /// Last local modification (set even when offline).
    required DateTime localUpdatedAt,

    /// Server `updated_at`; null until first synced (§5).
    DateTime? serverUpdatedAt,
  }) = _Account;
}
