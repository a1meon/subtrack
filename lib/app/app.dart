import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/remote/auth_callback_link.dart';
import '../features/home/home_controller.dart';
import '../features/settings/reminder_controller.dart';
import 'appearance.dart';
import 'deep_link_bridge.dart';
import 'di.dart';
import 'router.dart';
import 'theme/app_motion.dart';
import 'theme/app_theme.dart';
import 'window_appearance.dart';

/// The app's only locale (simplified Chinese).
const Locale appLocale = Locale('zh', 'CN');

/// Root widget; defaults to following system appearance unless changed in 设置 › 偏好 › 外观.
class SubTrackApp extends ConsumerStatefulWidget {
  const SubTrackApp({super.key, this.router, this.platform});

  /// Optional router override (tests create a fresh router per test).
  final GoRouter? router;

  /// Optional platform override for theme/window-appearance tests.
  final TargetPlatform? platform;

  @override
  ConsumerState<SubTrackApp> createState() => _SubTrackAppState();
}

class _SubTrackAppState extends ConsumerState<SubTrackApp> {
  AppLifecycleListener? _lifecycleListener;
  StreamSubscription<String>? _deepLinkSub;

  @override
  void initState() {
    super.initState();
    unawaited(
      syncWindowAppearance(
        ref.read(appearanceProvider),
        platform: widget.platform,
      ),
    );
    unawaited(ref.read(notificationPermissionProvider.notifier).sync());
    _deepLinkSub = DeepLinkBridge.links.listen(_handleDeepLink);
    unawaited(DeepLinkBridge.start());
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        ref.read(appearanceProvider.notifier).refresh();
        unawaited(ref.read(notificationPermissionProvider.notifier).sync());
      },
    );
  }

  Future<void> _handleDeepLink(String rawUrl) async {
    if (!mounted) return;
    final parsed = parseAuthCallbackLink(rawUrl);
    if (parsed == null) return;
    try {
      await ref.read(syncServiceProvider).completeAuthCallback(rawUrl);
    } on Object {
      // Errors on deep-link auth callbacks are surfaced silently or via sync UI.
    }
  }

  @override
  void dispose() {
    unawaited(_deepLinkSub?.cancel());
    _lifecycleListener?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = widget.router ?? appRouter;
    final reducedMotion = AppMotionV2.isReduced(context);
    ref
      ..listen(appearanceProvider, (_, next) {
        unawaited(syncWindowAppearance(next, platform: widget.platform));
      })
      ..listen(reminderOpenRequestsProvider, (_, next) {
        if (next case AsyncData(:final value) when value.isNotEmpty) {
          unawaited(
            openReminderNotification(
              router: router,
              subscriptions: ref.read(subscriptionRepositoryProvider),
              subscriptionIds: value,
              onSelectSubscription: (id) =>
                  ref.read(selectedSubscriptionProvider.notifier).select(id),
            ),
          );
        }
      });
    return MaterialApp.router(
      title: 'SubTrack',
      debugShowCheckedModeBanner: false,
      // The UI is Chinese only; pickers and system strings follow it.
      locale: appLocale,
      supportedLocales: const [appLocale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(Brightness.light, platform: widget.platform),
      darkTheme: buildAppTheme(Brightness.dark, platform: widget.platform),
      themeMode: ref.watch(appearanceProvider),
      themeAnimationDuration: reducedMotion
          ? AppMotionV2.reduced
          : AppMotionV2.base,
      themeAnimationCurve: AppMotionV2.standard,
      routerConfig: router,
    );
  }
}
