import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/env.dart';
import '../../shared/app_logger.dart';
import 'secure_session_local_storage.dart';

/// Build-time Supabase project configuration (docs/supabase-setup.md §1).
///
/// Only the project URL and the public publishable key are ever present in the
/// client; secret keys and database credentials must never enter the app.
@immutable
class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.publishableKey});

  factory SupabaseConfig.fromEnv() => const SupabaseConfig(
    url: AppEnv.supabaseUrl,
    publishableKey: AppEnv.supabasePublishableKey,
  );

  final String url;
  final String publishableKey;

  /// True only when both [url] and [publishableKey] are non-empty and [url]
  /// parses as an http(s) URI with a host.
  bool get isConfigured {
    final trimmedUrl = url.trim();
    final trimmedKey = publishableKey.trim();
    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) return false;
    final uri = Uri.tryParse(trimmedUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return false;
    return uri.scheme == 'https' || uri.scheme == 'http';
  }

  String get sessionStorageKey {
    final host = Uri.tryParse(url.trim())?.host ?? 'subtrack';
    final prefix = host.split('.').first;
    return 'subtrack-sb-$prefix-auth-token';
  }

  /// Never prints [publishableKey].
  @override
  String toString() =>
      'SupabaseConfig(configured: $isConfigured, host: ${Uri.tryParse(url)?.host ?? ''})';
}

typedef SupabaseSdkInitializer = Future<SupabaseClient> Function({
  required String url,
  required String publishableKey,
  required String sessionStorageKey,
});

/// Initializes the Supabase SDK when configured, or stays in local-only mode
/// when build-time defines are absent (docs/architecture.md §4, §16.3;
/// docs/supabase-setup.md §1.4).
class SupabaseBootstrap {
  SupabaseBootstrap({
    SupabaseConfig? config,
    SupabaseSdkInitializer? initializer,
  }) : _config = config ?? SupabaseConfig.fromEnv(),
       _initializer = initializer ?? _defaultInitializer;

  final SupabaseConfig _config;
  final SupabaseSdkInitializer _initializer;
  SupabaseClient? _client;
  bool _initialized = false;

  SupabaseClient? get client => _client;
  bool get isInitialized => _initialized;

  /// Initializes Supabase once when [_config.isConfigured] is true.
  ///
  /// Returns `true` if a live [SupabaseClient] is ready, `false` when running
  /// in local-only mode (unconfigured or initialization failed). Never throws
  /// so offline/local-only usage is never blocked.
  Future<bool> initialize() async {
    if (_initialized) return _client != null;
    if (!_config.isConfigured) {
      appLogger.i('Supabase not configured; running in local-only mode.');
      return false;
    }
    try {
      _client = await _initializer(
        url: _config.url.trim(),
        publishableKey: _config.publishableKey.trim(),
        sessionStorageKey: _config.sessionStorageKey,
      );
      _initialized = true;
      appLogger.i('Supabase client initialized.');
      return true;
    } on Object catch (e) {
      appLogger.w(
        'Supabase initialization failed; continuing in local-only mode: $e',
      );
      _client = null;
      _initialized = false;
      return false;
    }
  }

  static Future<SupabaseClient> _defaultInitializer({
    required String url,
    required String publishableKey,
    required String sessionStorageKey,
  }) async {
    final instance = await Supabase.initialize(
      url: url,
      publishableKey: publishableKey,
      // Keep Supabase's raw debugPrint off so tokens/sessions never bypass
      // LogRedactor.
      debug: false,
      authOptions: FlutterAuthClientOptions(
        // Email OTP flow does not use magic-link deep links (§4).
        detectSessionInUri: false,
        localStorage: SecureSessionLocalStorage(
          persistSessionKey: sessionStorageKey,
        ),
      ),
    );
    return instance.client;
  }

  // App-wide singleton used by `main.dart` and `di.dart`.
  static SupabaseBootstrap _shared = SupabaseBootstrap();

  static SupabaseClient? get clientOrNull => _shared.client;

  static Future<bool> initializeIfConfigured({SupabaseConfig? config}) {
    if (config != null) {
      _shared = SupabaseBootstrap(config: config);
    }
    return _shared.initialize();
  }

  @visibleForTesting
  static void resetForTest({
    SupabaseConfig? config,
    SupabaseSdkInitializer? initializer,
  }) {
    _shared = SupabaseBootstrap(config: config, initializer: initializer);
  }
}
