/// Build-time configuration from `--dart-define-from-file`.
///
/// Copy `config/supabase.example.json` to `config/supabase.local.json`
/// (git-ignored) and run with
/// `--dart-define-from-file=config/supabase.local.json`.
/// Without it the app runs local-only (§16.3, docs/supabase-setup.md).
abstract final class AppEnv {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Base64-encoded 32-byte Ed25519 public key used to verify remote reader
  /// rules and `index.json` (docs/architecture.md §3.3).
  static const String rulePublicKey = String.fromEnvironment('RULE_PUBLIC_KEY');

  /// `--dart-define=SUBTRACK_FAKE_DATA=true` runs on the in-memory fakes
  /// (sample data, nothing persisted, no notifications) instead of the
  /// local database. For UI development and screenshots.
  static const bool useFakeData = bool.fromEnvironment('SUBTRACK_FAKE_DATA');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  static bool get hasRulePublicKey => rulePublicKey.isNotEmpty;
}
