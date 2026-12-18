/// Safe Darwin installer mounting, app termination, and allowlisted update URL
/// launcher for SubTrack (iOS 17+ / macOS 14+).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Platform bridge to the Darwin `UpdaterPlatformPlugin` over MethodChannel
/// `app.subtrack/updater_platform`.
///
/// On non-Darwin platforms (or tests without a registered channel), every call
/// safely returns `null` / `false` without throwing.
class UpdaterPlatform {
  const UpdaterPlatform({MethodChannel? channel})
    : _channel = channel ?? defaultChannel;

  static const MethodChannel defaultChannel = MethodChannel(
    'app.subtrack/updater_platform',
  );

  final MethodChannel _channel;

  /// Returns the canonical path to the app-controlled `subtrack-updates`
  /// cache/temp directory, or `null` when unavailable.
  Future<String?> getUpdateCacheDir() async {
    try {
      final result = await _channel.invokeMethod<Object?>('getUpdateCacheDir');
      return result is String && result.isNotEmpty ? result : null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// macOS: mounts/opens a verified `.dmg` located strictly inside the
  /// controlled `subtrack-updates/` directory via `NSWorkspace.shared.open`.
  /// Returns `false` on iOS, non-Darwin platforms, or when validation fails.
  Future<bool> openInstaller(String filePath) async {
    if (filePath.isEmpty) return false;
    try {
      final result = await _channel.invokeMethod<Object?>(
        'openInstaller',
        filePath,
      );
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// macOS: terminates the current application so the user can drag-install
  /// the mounted `.dmg` into `/Applications`. No-op returning `false` on iOS.
  Future<bool> quitForInstall() async {
    try {
      final result = await _channel.invokeMethod<Object?>('quitForInstall');
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens an allowlisted external update URL (`https://testflight.apple.com`
  /// / `https://apps.apple.com` on iOS; plus official three-source
  /// `/a1meon/subtrack-releases/` release pages on macOS, `a1meon_admin` on Gitee).
  Future<bool> openExternalUpdatePage(Uri url) async {
    if (!isAllowlistedExternalUrl(url, isMacOS: _isMacOS)) return false;
    try {
      final result = await _channel.invokeMethod<Object?>(
        'openExternalUpdatePage',
        url.toString(),
      );
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static bool get _isMacOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  /// Official release mirrors and their allowed path prefix. The Gitee
  /// namespace differs from CNB and GitHub.
  static const Map<String, String> _officialReleasePathPrefixes = {
    'cnb.cool': '/a1meon/subtrack-releases/',
    'gitee.com': '/a1meon_admin/subtrack-releases/',
    'github.com': '/a1meon/subtrack-releases/',
  };

  /// Dart-side mirror of the native allowlist check (defense-in-depth).
  static bool isAllowlistedExternalUrl(Uri url, {required bool isMacOS}) {
    if (url.scheme.toLowerCase() != 'https') return false;
    if (url.userInfo.isNotEmpty) return false;
    final host = url.host.toLowerCase();
    if (host.isEmpty) return false;
    if (host == 'testflight.apple.com' || host == 'apps.apple.com') {
      return true;
    }
    final officialPathPrefix = _officialReleasePathPrefixes[host];
    if (isMacOS && officialPathPrefix != null) {
      final raw = url.toString().toLowerCase();
      if (raw.contains('%2e') || raw.contains('%2f') || raw.contains('%5c')) {
        return false;
      }
      if (!url.path.startsWith(officialPathPrefix)) return false;
      if (url.pathSegments.any((s) => s == '..' || s == '.')) return false;
      return true;
    }
    return false;
  }
}
