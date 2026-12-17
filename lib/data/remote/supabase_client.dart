/// Supabase client wiring (docs/architecture.md §4, §16.3).
///
/// TODO(B2/B3): call `Supabase.initialize(url: AppEnv.supabaseUrl,
/// anonKey: AppEnv.supabaseAnonKey)` when both are configured; the app must
/// keep working fully offline when they are not.
class SupabaseClientProvider {}
