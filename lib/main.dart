import 'dart:ffi';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/appearance.dart';
import 'app/demo_seed.dart';
import 'app/di.dart';
import 'app/env.dart';
import 'app/system_proxy_http_overrides.dart';
import 'data/remote/supabase_client.dart';
import 'standalone/mac_email_auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppEnv.standaloneMac) {
    await _startStandaloneMac();
    return;
  }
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

// Same application shell, scheduler and repositories as the standard Mac
// release, with its own database file. Cloud sync runs when the build carries
// the public client configuration; otherwise all Dart HTTP stays blocked.
Future<void> _startStandaloneMac() async {
  if (AppEnv.hasSupabase) {
    await SystemProxyHttpOverrides.install();
    await SupabaseBootstrap.initializeIfConfigured();
  } else {
    HttpOverrides.global = MacLoginNetwork();
  }
  final container = ProviderContainer();
  try {
    if (!Platform.isMacOS ||
        AppEnv.localTrial ||
        AppEnv.useFakeData ||
        AppEnv.hasAnyUpdateSource) {
      throw StateError('Invalid standalone build');
    }
    if (const bool.fromEnvironment('SUBTRACK_MAC_WINDOW')) {
      final support = DynamicLibrary.open(
        '${File(Platform.resolvedExecutable).parent.parent.path}/Frameworks/SubTrackWindow.dylib',
      );
      support.lookupFunction<Void Function(), void Function()>(
        'STConfigureWindow',
      )();
    }
    await container.read(appearanceProvider.notifier).load();
    container.read(backendLifecycleProvider);
    runApp(
      UncontrolledProviderScope(
        container: container,
        child: const SubTrackApp(),
      ),
    );
  } on Object {
    container.dispose();
    // Refuse a replacement data store if the saved file cannot be opened.
    runApp(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(child: Text('无法打开本机数据。请检查可用空间和访问权限，再重新启动 SubTrack。')),
        ),
      ),
    );
  }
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
