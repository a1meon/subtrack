/// Downloads and caches reader rules from the public Supabase Storage
/// bucket `reader-rules/` once a day with ETag (docs/architecture.md §3.3).
///
/// TODO(B6): fall back to bundled rules when verification fails.
class RuleStore {}
