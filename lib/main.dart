import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/appearance.dart';
import 'app/demo_seed.dart';
import 'app/di.dart';
import 'app/env.dart';
import 'app/system_proxy_http_overrides.dart';
import 'data/remote/supabase_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Install OS proxy overrides before SupabaseBootstrap so Auth, Postgrest,
  // Realtime WebSocket and RuleStore HTTP clients all pick up the system proxy.
  await SystemProxyHttpOverrides.install();
  if (!AppEnv.useFakeData) {
    await SupabaseBootstrap.initializeIfConfigured();
  }
  // Providers pick the in-memory fakes or the local database according to
  // --dart-define=SUBTRACK_FAKE_DATA (see di.dart).
  final container = ProviderContainer();
  await container.read(appearanceProvider.notifier).load();
  if (await _shouldSeed(container)) await seedDemoData(container);
  // Database housekeeping and reminder scheduling; null (skipped) on fakes.
  container.read(backendLifecycleProvider);
  runApp(
    UncontrolledProviderScope(container: container, child: const SubTrackApp()),
  );
}

/// DEMO=rich adds sample rows through the repositories. On the persistent
/// database that would add them again on every launch, so there it only
/// seeds an empty database.
Future<bool> _shouldSeed(ProviderContainer container) async {
  if (demoMode != 'rich' || container.read(useFakeDataProvider)) return true;
  final home = await container
      .read(subscriptionRepositoryProvider)
      .watchHome()
      .first;
  return home.isEmpty;
}
