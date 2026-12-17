import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'appearance.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// The app's only locale (simplified Chinese).
const Locale appLocale = Locale('zh', 'CN');

/// Root widget; appearance follows the system unless set in 设置 › 外观.
class SubTrackApp extends ConsumerWidget {
  const SubTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'SubTrack',
      debugShowCheckedModeBanner: false,
      // The UI is Chinese only; pickers and system strings follow it.
      locale: appLocale,
      supportedLocales: const [appLocale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: ref.watch(appearanceProvider),
      routerConfig: appRouter,
    );
  }
}
