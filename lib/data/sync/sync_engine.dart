/// Two-way sync between drift and Supabase (docs/architecture.md §5):
/// push dirty rows, incremental pull by `updated_at`, Realtime, last writer
/// wins by server time, soft deletes.
///
/// TODO(B3): implement and expose through `SyncService`.
class SyncEngine {}
