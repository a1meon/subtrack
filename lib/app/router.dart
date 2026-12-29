import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repositories/subscription_repository.dart';
import '../features/accounts/view/platform_detail_page.dart';
import '../features/home/view/home_page.dart';
import '../features/reader/view/read_flow_page.dart';
import '../features/settings/view/mac_account_page.dart';
import '../features/settings/view/reminder_settings_page.dart';
import '../features/settings/view/saved_logins_page.dart';
import '../features/settings/view/settings_page.dart';
import '../features/settings/view/sync_account_page.dart';
import '../features/subscriptions/view/subscription_edit_page.dart';
import '../standalone/mac_email_auth.dart';
import 'env.dart';
import 'routes.dart';

/// App router. Phones push pages; wide windows keep everything on the
/// multi-pane home and open forms as panels (see HomeWide).
final GoRouter appRouter = createAppRouter();

/// Builds a fresh router (tests create one per test).
GoRouter createAppRouter({String initialLocation = Routes.home}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: Routes.home, builder: (context, state) => const HomePage()),
    if (macLoginEnabled)
      GoRoute(
        path: Routes.macAccount,
        builder: (context, state) => const MacAccountPage(),
      ),
    GoRoute(
      path: Routes.platformDetail,
      builder: (context, state) => PlatformDetailPage(
        platformId: state.pathParameters['platformId']!,
        highlightAccountId: state.uri.queryParameters['account'],
      ),
    ),
    GoRoute(
      path: Routes.subscriptionNew,
      pageBuilder: (context, state) => MaterialPage(
        fullscreenDialog: true,
        child: SubscriptionEditPage(
          platformId: state.uri.queryParameters['platform'],
          accountId: state.uri.queryParameters['account'],
        ),
      ),
    ),
    GoRoute(
      path: Routes.subscriptionEdit,
      pageBuilder: (context, state) => MaterialPage(
        fullscreenDialog: true,
        child: SubscriptionEditPage(
          subscriptionId: state.pathParameters['subscriptionId'],
        ),
      ),
    ),
    if (AppEnv.webReader)
      GoRoute(
        path: Routes.readFlow,
        pageBuilder: (context, state) => MaterialPage(
          child: ReadFlowPage(
            platformId: state.uri.queryParameters['platform'] ?? '',
            accountId: state.uri.queryParameters['account'],
            relogin: state.uri.queryParameters['relogin'] == '1',
          ),
        ),
      ),
    GoRoute(
      path: Routes.settings,
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: Routes.reminderSettings,
      builder: (context, state) => const ReminderSettingsPage(),
    ),
    GoRoute(
      path: Routes.syncSettings,
      builder: (context, state) => const SyncAccountPage(),
    ),
    if (!AppEnv.manualEntryOnly)
      GoRoute(
        path: Routes.savedLogins,
        builder: (context, state) => const SavedLoginsPage(),
      ),
  ],
);

/// Handles a tapped reminder notification (`ReminderScheduler.openRequests`):
/// a single existing subscription opens its platform detail with its account
/// highlighted (and selects it on wide layouts); multiple or missing ids go
/// to the home list (docs/design/04 §5).
Future<void> openReminderNotification({
  required GoRouter router,
  required SubscriptionRepository subscriptions,
  required List<String> subscriptionIds,
  void Function(String? subscriptionId)? onSelectSubscription,
}) async {
  if (subscriptionIds.isEmpty) return;
  if (subscriptionIds.length == 1) {
    final view = await subscriptions.watch(subscriptionIds.single).first;
    if (view != null) {
      onSelectSubscription?.call(view.subscription.id);
      router.go(Routes.home);
      unawaited(
        router.push(
          Routes.platform(view.platform.id, accountId: view.account.id),
        ),
      );
      return;
    }
  }
  router.go(Routes.home);
}
