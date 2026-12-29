import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/supabase_client.dart';
import '../data/repositories/sync_auth_exception.dart';
import 'di.dart';
import 'env.dart';

/// Only a configured production build can retry SDK startup. Keep the
/// database, router and all device-local providers alive across retries.
final retrySyncStartupProvider = Provider<Future<bool> Function()>((ref) {
  Future<bool>? current;
  Future<bool> recover() async {
    if (AppEnv.localTrial ||
        !AppEnv.hasSupabase ||
        ref.read(useFakeDataProvider)) {
      return false;
    }
    if (ref.read(syncEngineProvider) != null) return true;
    if (!await SupabaseBootstrap.initializeIfConfigured() || !ref.mounted) {
      return false;
    }
    ref.invalidate(syncEngineProvider);
    final engine = ref.read(syncEngineProvider);
    if (engine == null) return false;
    await engine.start();
    return true;
  }

  return () => current ??= recover().whenComplete(() => current = null);
});

/// Why the last sign-in link from an email did not work; shown on the login
/// page, since the link opens the app from outside.
final authLinkFailureProvider =
    NotifierProvider<AuthLinkFailure, SyncAuthErrorKind?>(AuthLinkFailure.new);

class AuthLinkFailure extends Notifier<SyncAuthErrorKind?> {
  @override
  SyncAuthErrorKind? build() => null;

  void clear() => state = null;

  void report(Object error) => state = error is SyncAuthException
      ? error.kind
      : SyncAuthErrorKind.unknown;
}
