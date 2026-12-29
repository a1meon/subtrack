import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/app.dart' show appLocale;
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/env.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/data/remote/local_only_sync_service.dart';
import 'package:subtrack/data/remote/supabase_client.dart';
import 'package:subtrack/data/repositories/sync_state.dart';
import 'package:subtrack/data/sync/sync_engine.dart';
import 'package:subtrack/features/settings/view/sync_account_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/local/local_test_env.dart';
import '../../helpers/pump_app.dart';

// Run twice, with no defines and with the offline fixture in README.md.
// No SDK persistence, remote requests, production databases or real credentials.
void main() {
  const withFixture = bool.fromEnvironment('SYNC_TEST_FIXTURE');
  const mode = withFixture ? 'configured' : 'local only';

  Future<ProviderContainer> start({bool fail = false}) async {
    final env = LocalTestEnv();
    addTearDown(env.dispose);
    expect(AppEnv.hasSupabase, withFixture);
    if (withFixture) {
      expect(AppEnv.supabaseUrl == 'https://sync.invalid', isTrue);
      expect(AppEnv.supabasePublishableKey == 'offline-fixture', isTrue);
    }
    var firstAttempt = true;
    final fixtureClient = withFixture
        ? SupabaseClient(
            AppEnv.supabaseUrl,
            AppEnv.supabasePublishableKey,
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          )
        : null;
    if (fixtureClient != null) addTearDown(fixtureClient.dispose);
    SupabaseBootstrap.resetForTest(
      initializer:
          ({
            required url,
            required publishableKey,
            required sessionStorageKey,
          }) async {
            if (fail && firstAttempt) {
              firstAttempt = false;
              throw StateError('SDK unavailable');
            }
            return fixtureClient!;
          },
    );
    addTearDown(SupabaseBootstrap.resetForTest);
    final ready = await SupabaseBootstrap.initializeIfConfigured();
    expect(ready, withFixture && !fail);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(env.db),
        clockProvider.overrideWithValue(env.clock),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(useFakeDataProvider), isFalse);
    await container.read(syncEngineProvider)?.start();
    return container;
  }

  for (final width in [390.0, 800.0, 1160.0]) {
    testWidgets('$mode at width $width uses the correct service and route', (
      tester,
    ) async {
      // The SDK owns a JSON worker isolate. Create it outside the widget
      // clock so disposal can await the isolate after the widget is gone.
      final container = (await tester.runAsync(start))!;
      final service = container.read(syncServiceProvider);
      if (withFixture) {
        expect(service, isA<SyncEngine>());
        expect((service as SyncEngine).currentState, isA<SyncSignedOut>());
      } else {
        expect(service, isA<LocalOnlySyncService>());
      }
      // Only the surrounding home data is fake. Use the service from real DI.
      await pumpApp(
        tester,
        size: Size(width, 780),
        platform: width == 390 ? TargetPlatform.iOS : TargetPlatform.macOS,
        overrides: [syncServiceProvider.overrideWithValue(service)],
      );
      if (!withFixture) expect(find.text('登录同步'), findsNothing);
      final entry = width == 800
          ? find.byTooltip('云同步')
          : find.text(withFixture ? '登录同步' : '云同步 · 仅本地');
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.text('云同步'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sync_email_field')),
        withFixture ? findsOneWidget : findsNothing,
      );
      expect(find.text(withFixture ? '发送登录邮件' : '仅本地模式'), findsOneWidget);
      if (!withFixture) {
        expect(find.text('此版本未配置云同步，数据保存在本机。'), findsOneWidget);
      }
    });
  }

  if (withFixture) {
    testWidgets('SDK startup failure is distinct from a local-only build', (
      tester,
    ) async {
      final container = (await tester.runAsync(() => start(fail: true)))!;
      final db = container.read(appDatabaseProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: appLocale,
            supportedLocales: const [appLocale],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildAppTheme(
              Brightness.light,
              platform: TargetPlatform.iOS,
            ),
            home: const SyncAccountPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('云同步启动失败'), findsOneWidget);
      expect(find.text('发送登录邮件'), findsNothing);
      await tester.tap(find.text('重新连接'));
      await tester.pumpAndSettle();
      expect(container.read(syncServiceProvider), isA<SyncEngine>());
      expect(container.read(appDatabaseProvider), same(db));
      expect(find.text('发送登录邮件'), findsOneWidget);
      expect(find.text('重新连接'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }
}
