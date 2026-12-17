import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Native macOS window channel that keeps the title bar aligned with the
/// in-app appearance setting (system / light / dark).
const windowAppearanceChannel = MethodChannel('app.subtrack/window_appearance');

/// Applies [mode] to the native macOS window appearance; no-op elsewhere.
Future<void> syncWindowAppearance(
  ThemeMode mode, {
  TargetPlatform? platform,
}) async {
  if (kIsWeb) return;
  if ((platform ?? defaultTargetPlatform) != TargetPlatform.macOS) return;
  try {
    await windowAppearanceChannel.invokeMethod<void>(
      'setAppearance',
      mode.name,
    );
  } on MissingPluginException {
    // Tests and platforms without the macOS runner channel.
  } on PlatformException {
    // Non-fatal cosmetic hint.
  }
}
