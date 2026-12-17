import 'package:go_router/go_router.dart';

import '../features/accounts/view/platform_detail_page.dart';
import '../features/home/view/home_page.dart';
import '../features/settings/view/reminder_settings_page.dart';
import '../features/settings/view/settings_page.dart';
import '../features/subscriptions/view/subscription_edit_page.dart';
import 'routes.dart';

/// App router. Wide-screen (Mac) multi-column layout is task F2/F3.
final GoRouter appRouter = GoRouter(
  routes: [
    GoRoute(path: Routes.home, builder: (context, state) => const HomePage()),
    GoRoute(
      path: Routes.platformDetail,
      builder: (context, state) =>
          PlatformDetailPage(platformId: state.pathParameters['platformId']!),
    ),
    GoRoute(
      path: Routes.subscriptionNew,
      builder: (context, state) => const SubscriptionEditPage(),
    ),
    GoRoute(
      path: Routes.subscriptionEdit,
      builder: (context, state) => SubscriptionEditPage(
        subscriptionId: state.pathParameters['subscriptionId'],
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
