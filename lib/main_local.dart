import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart' show SubTrackApp, appLocale;
import 'app/appearance.dart';
import 'app/env.dart';
import 'app/router.dart';
import 'app/theme/app_theme.dart';
import 'standalone/local_session.dart';
import 'standalone/mac_email_auth.dart';

class _LocalNetworkBlock extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw const SocketException('HTTP disabled in local trial');
}

Future<void> main() async {
  HttpOverrides.global = AppEnv.standalonePhone
      ? MacLoginNetwork()
      : _LocalNetworkBlock();
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (!AppEnv.localTrial ||
        !AppEnv.useFakeData ||
        AppEnv.hasAnyUpdateSource ||
        AppEnv.supabaseUrl.isNotEmpty ||
        AppEnv.supabasePublishableKey.isNotEmpty) {
      throw StateError('Non-local configuration rejected');
    }
    const storage = MethodChannel('app.subtrack.localtest/storage');
    final path = await storage.invokeMethod<String>('directory');
    if (path == null || !path.endsWith('/SubTrackLocalTrial')) {
      throw StateError('Invalid storage root');
    }
    final session = await LocalSession.open(
      Directory(path),
      await manualCatalog(),
    );
    runApp(LocalPhone(session: session));
  } on Object {
    // Never create a replacement database or fall back to the production app.
    runApp(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text('无法打开本机数据。请检查可用空间后重新打开，请勿删除应用。'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LocalPhone extends StatefulWidget {
  const LocalPhone({required this.session, super.key});
  final LocalSession session;
  @override
  State<LocalPhone> createState() => _LocalPhoneState();
}

class _LocalPhoneState extends State<LocalPhone> {
  final router = createAppRouter();
  late final AppLifecycleListener listener;
  @override
  void initState() {
    super.initState();
    listener = AppLifecycleListener(
      onResume: () => unawaited(widget.session.resume()),
    );
  }

  @override
  void dispose() {
    listener.dispose();
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UncontrolledProviderScope(
    container: widget.session.providers,
    child: AppEnv.standalonePhone
        ? SubTrackApp(router: router, platform: TargetPlatform.iOS)
        : Consumer(
            builder: (context, ref, _) => MaterialApp.router(
              title: 'SubTrack',
              debugShowCheckedModeBanner: false,
              locale: appLocale,
              supportedLocales: const [appLocale],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: buildAppTheme(
                Brightness.light,
                platform: TargetPlatform.iOS,
              ),
              darkTheme: buildAppTheme(
                Brightness.dark,
                platform: TargetPlatform.iOS,
              ),
              themeMode: ref.watch(appearanceProvider),
              routerConfig: router,
            ),
          ),
  );
}
