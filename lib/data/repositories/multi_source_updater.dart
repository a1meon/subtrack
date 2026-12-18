import '../../reader/rule_store.dart';
import 'app_update_models.dart';
import 'app_update_state.dart';

/// Three-source (`cnb.cool -> Gitee -> GitHub`) release verification and update
/// service (docs/architecture.md §11.2, §13.2).
///
/// Never throws on network, mirror, or signature errors; failures are reported
/// via return values and [watchState] with redacted messages.
abstract interface class MultiSourceUpdater {
  /// Emits [currentState] immediately, followed by all subsequent transitions.
  Stream<AppUpdateState> watchState();

  /// Synchronous snapshot of the latest updater state.
  AppUpdateState get currentState;

  /// Currently dismissed non-mandatory version string, if any (local-only).
  String? get dismissedVersion;

  /// Emits [dismissedVersion] immediately, followed by updates when dismissed
  /// version changes.
  Stream<String?> watchDismissedVersion();

  /// Marks [version] as dismissed locally for non-mandatory updates
  /// (`currentVersion >= minSupportedVersion`). Ignored for mandatory updates.
  Future<void> dismissVersion(String version);

  /// Checks P1 CNB -> P2 Gitee -> P3 GitHub for a newer Ed25519-signed
  /// `latest.json`. Respects the 24h throttle unless [force] is `true`.
  Future<AppUpdateCheckResult> checkAppUpdate({bool force = false});

  /// Checks P1 CNB -> P2 Gitee -> P3 GitHub for double-signed
  /// `rules-latest.json` (with fallback compatibility for legacy `index.json`).
  Future<RuleRefreshReport> checkRuleUpdates({bool force = false});

  /// macOS: streams the installer from P1 -> P2 -> P3 mirrors into the
  /// controlled `subtrack-updates/` temp directory, reports download progress,
  /// and verifies SHA-256 against the signed [release] (immediately deleting
  /// any mismatched file). Returns the verified file path on success, or `null`
  /// on failure / cancellation.
  ///
  /// iOS: always refuses binary download and returns `null`.
  Future<String?> downloadUpdate(AppUpdateRelease release);

  /// Cancels an active download and cleans up partial temporary files.
  Future<void> cancelDownload();

  /// macOS: re-checks the verified `.dmg` inside `subtrack-updates/` and opens
  /// it via `NSWorkspace.shared.open`. Returns `false` on iOS or failure.
  Future<bool> openInstaller(String filePath);

  /// macOS: terminates the current app so the user can drag-install the mounted
  /// `.dmg` into `/Applications`. No-op on iOS.
  Future<void> quitForInstall();

  /// Opens an allowlisted external update page (`testflight.apple.com` /
  /// `apps.apple.com` on iOS; plus official `/a1meon/subtrack-releases/` pages
  /// on macOS, `a1meon_admin` on Gitee).
  Future<bool> openExternalUpdatePage(Uri url);
}
