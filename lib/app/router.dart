import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/accounts/view/platform_detail_page.dart';
import '../features/home/view/home_page.dart';
import '../features/reader/view/read_flow_page.dart';
import '../features/settings/view/reminder_settings_page.dart';
import '../features/settings/view/settings_page.dart';
import '../features/subscriptions/view/subscription_edit_page.dart';
import 'routes.dart';

/// App router. Phones push pages; wide windows keep everything on the
/// multi-pane home and open forms as panels (see HomeWide).
final GoRouter appRouter = createAppRouter();

/// Builds a fresh router (tests create one per test).
GoRouter createAppRouter({String initialLocation = Routes.home}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: Routes.home, builder: (context, state) => const HomePage()),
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
  ],
);
