import 'package:flutter/foundation.dart';
import 'package:updater_platform/updater_platform.dart';

/// Target operating system relevant to updater behavior.
enum UpdaterTargetPlatform { macOS, iOS, other }

/// Testable abstraction over the local Darwin `updater_platform` plugin.
abstract interface class UpdaterPlatformBridge {
  UpdaterTargetPlatform get platform;

  /// Canonical path to the controlled `subtrack-updates/` directory, or `null`
  /// when running outside Darwin.
  Future<String?> getUpdateCacheDir();

  /// macOS: opens a verified `.dmg` inside `subtrack-updates/` via
  /// `NSWorkspace.shared.open`.
  Future<bool> openInstaller(String filePath);

  /// macOS: terminates the current app for drag-to-`/Applications` install.
  Future<bool> quitForInstall();

  /// Opens an allowlisted external update URL (`testflight.apple.com` /
  /// `apps.apple.com` on iOS; plus official `/a1meon/subtrack-releases/` pages
  /// on macOS).
  Future<bool> openExternalUpdatePage(Uri url);
}

/// Default [UpdaterPlatformBridge] backed by `plugins/updater_platform`.
class PluginUpdaterPlatformBridge implements UpdaterPlatformBridge {
  const PluginUpdaterPlatformBridge({
    UpdaterPlatform? plugin,
    UpdaterTargetPlatform? platformOverride,
  }) : _plugin = plugin ?? const UpdaterPlatform(),
       _platformOverride = platformOverride;

  final UpdaterPlatform _plugin;
  final UpdaterTargetPlatform? _platformOverride;

  @override
  UpdaterTargetPlatform get platform {
    final override = _platformOverride;
    if (override != null) return override;
    if (kIsWeb) return UpdaterTargetPlatform.other;
    return switch (defaultTargetPlatform) {
      TargetPlatform.macOS => UpdaterTargetPlatform.macOS,
      TargetPlatform.iOS => UpdaterTargetPlatform.iOS,
      _ => UpdaterTargetPlatform.other,
    };
  }

  @override
  Future<String?> getUpdateCacheDir() => _plugin.getUpdateCacheDir();

  @override
  Future<bool> openInstaller(String filePath) =>
      _plugin.openInstaller(filePath);

  @override
  Future<bool> quitForInstall() => _plugin.quitForInstall();

  @override
  Future<bool> openExternalUpdatePage(Uri url) =>
      _plugin.openExternalUpdatePage(url);
}
