/// Build-time configuration from `--dart-define-from-file`.
///
/// Copy `lib/env/env.example.json` to `lib/env/env.local.json` (git-ignored)
/// and run with `--dart-define-from-file=lib/env/env.local.json`.
/// Without it the app runs local-only (§16.3).
abstract final class AppEnv {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// `--dart-define=SUBTRACK_FAKE_DATA=true` runs on the in-memory fakes
  /// (sample data, nothing persisted, no notifications) instead of the
  /// local database. For UI development and screenshots.
  static const bool useFakeData = bool.fromEnvironment('SUBTRACK_FAKE_DATA');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
