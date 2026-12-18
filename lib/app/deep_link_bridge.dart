import 'dart:async';

import 'package:flutter/services.dart';

import '../shared/app_logger.dart';
import '../shared/log_redactor.dart';

/// Zero-dependency native bridge (`app.subtrack/deep_link`) for:
/// 1. Receiving `subtrack://...` deep links on iOS & macOS (`onLink` /
///    `getInitialLink`).
/// 2. Opening validated `http(s)://` URLs in the system default browser
///    (`openExternalUrl`).
class DeepLinkBridge {
  DeepLinkBridge._();

  static const MethodChannel _channel = MethodChannel('app.subtrack/deep_link');
  static final StreamController<String> _links =
      StreamController<String>.broadcast();
  static bool _listening = false;

  /// Broadcast stream of incoming `subtrack://...` URLs.
  static Stream<String> get links {
    _ensureListening();
    return _links.stream;
  }

  /// Installs the native method call handler and checks for any cold-start
  /// initial link. Safe to call multiple times.
  static Future<void> start() async {
    _ensureListening();
    try {
      final initial = await _channel.invokeMethod<String>('getInitialLink');
      if (initial != null && initial.trim().isNotEmpty) {
        _links.add(initial.trim());
      }
    } on MissingPluginException {
      // Expected in unit tests and unsupported platforms.
    } on Object catch (e) {
      appLogger.w('DeepLinkBridge.start failed: ${LogRedactor.redact('$e')}');
    }
  }

  static void _ensureListening() {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onLink') {
        final raw = call.arguments as String?;
        if (raw != null && raw.trim().isNotEmpty) {
          _links.add(raw.trim());
        }
      }
      return null;
    });
  }

  /// Opens [uri] in the system default browser (`https://` or `http://` only).
  static Future<bool> openExternalBrowserUrl(Uri uri) async {
    final scheme = uri.scheme.toLowerCase();
    if ((scheme != 'https' && scheme != 'http') || uri.host.trim().isEmpty) {
      return false;
    }
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openExternalUrl',
        uri.toString(),
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on Object catch (e) {
      appLogger.w(
        'DeepLinkBridge.openExternalBrowserUrl failed: ${LogRedactor.redact('$e')}',
      );
      return false;
    }
  }
}
