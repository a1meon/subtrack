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
  /// rules and `index.json` / `rules-latest.json` (docs/architecture.md §3.3).
  static const String rulePublicKey = String.fromEnvironment(
    'RULE_PUBLIC_KEY',
    defaultValue: 'D/iGESfqfmWfk0l8f0+W0JluWh5P274nBi7pf9IkWiY=',
  );

  /// Base64-encoded 32-byte Ed25519 public key used to verify signed
  /// `latest.json` app update manifests (docs/architecture.md §11.2).
  static const String appUpdatePublicKey = String.fromEnvironment(
    'APP_UPDATE_PUBLIC_KEY',
    defaultValue: 'D/iGESfqfmWfk0l8f0+W0JluWh5P274nBi7pf9IkWiY=',
  );

  /// P1 (preferred): CNB release asset base URL (`a1meon/subtrack-releases`).
  /// Empty string disables this mirror.
  static const String updateSourceCnb = String.fromEnvironment(
    'UPDATE_SOURCE_CNB',
    defaultValue:
        'https://cnb.cool/a1meon/subtrack-releases/-/releases/download/latest/',
  );

  /// P2 (domestic fallback): Gitee release download base URL.
  /// Empty string disables this mirror.
  static const String updateSourceGitee = String.fromEnvironment(
    'UPDATE_SOURCE_GITEE',
    defaultValue:
        'https://gitee.com/a1meon_admin/subtrack-releases/releases/download/',
  );

  /// P2 (domestic fallback): Gitee OpenAPI v5 latest release endpoint used to
  /// resolve `tag_name` before fetching the release attachment.
  /// Empty string disables this mirror.
  static const String updateSourceGiteeApiLatest = String.fromEnvironment(
    'UPDATE_SOURCE_GITEE_API_LATEST',
    defaultValue: 'https://gitee.com/api/v5/repos/a1meon_admin/subtrack-releases/releases/latest',
  );

  /// P3 (international fallback): GitHub latest release download base URL.
  /// Empty string disables this mirror.
  static const String updateSourceGithub = String.fromEnvironment(
    'UPDATE_SOURCE_GITHUB',
    defaultValue:
        'https://github.com/a1meon/subtrack-releases/releases/latest/download/',
  );

  /// Build-time semantic version for update & rule compatibility checks
  /// (docs/architecture.md §11.2).
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '0.1.0',
  );

  /// Build-time monotonically increasing build number for update comparison.
  static const int appBuildNumber = int.fromEnvironment(
    'APP_BUILD_NUMBER',
    defaultValue: 1,
  );

  /// `--dart-define=SUBTRACK_FAKE_DATA=true` runs on the in-memory fakes
  /// (sample data, nothing persisted, no notifications) instead of the
  /// local database. For UI development and screenshots.
  static const bool useFakeData = bool.fromEnvironment('SUBTRACK_FAKE_DATA');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  static bool get hasRulePublicKey => rulePublicKey.isNotEmpty;

  static bool get hasAppUpdatePublicKey => appUpdatePublicKey.isNotEmpty;

  static bool get hasAnyUpdateSource =>
      updateSourceCnb.trim().isNotEmpty ||
      (updateSourceGitee.trim().isNotEmpty &&
          updateSourceGiteeApiLatest.trim().isNotEmpty) ||
      updateSourceGithub.trim().isNotEmpty;
}
