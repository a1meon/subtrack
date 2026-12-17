// Acceptance check for the 60-pending limit (§8) with the real
// flutter_local_notifications plugin on macOS / iOS:
//
//   flutter test integration_test/pending_notifications_test.dart -d macos
//   flutter test integration_test/pending_notifications_test.dart -d <ios-simulator-id>
//
// On iOS / macOS, the test checks notification permission after initialization
// and, if not yet enabled, requests `provisional: true` only (which silently
// grants provisional authorization without showing an interactive system alert
// dialog). If permission is still disabled afterwards (for example, manually
// turned off in System Settings → Notifications → subtrack), the test prints
// an explanation and skips the assertions instead of failing with 0 pending.
// It cancels all pending notifications of the app before and after, so do not
// run it on a device whose real reminders you want to keep (they come back on
// the next launch / resume anyway).
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:subtrack/data/local/drift_device_settings_store.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reminders/local_notifications_gateway.dart';
import 'package:subtrack/reminders/reminder_planner.dart';
import 'package:subtrack/reminders/reminder_scheduler.dart';

import '../test/data/local/local_test_env.dart';

bool _isPermissionEnabled(NotificationsEnabledOptions? options) =>
    options != null && (options.isEnabled || options.isProvisionalEnabled);

Future<bool> _ensureNotificationPermission(
  FlutterLocalNotificationsPlugin plugin,
) async {
  final ios = plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();
  if (ios != null) {
    final before = await ios.checkPermissions();
    if (_isPermissionEnabled(before)) return true;
    await ios.requestPermissions(provisional: true);
    final after = await ios.checkPermissions();
    return _isPermissionEnabled(after);
  }

  final macos = plugin
      .resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin
      >();
  if (macos != null) {
    final before = await macos.checkPermissions();
    if (_isPermissionEnabled(before)) return true;
    await macos.requestPermissions(provisional: true);
    final after = await macos.checkPermissions();
    return _isPermissionEnabled(after);
  }

  return true;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the OS holds at most 60 pending reminders', (tester) async {
    await tester.runAsync(() async {
      final env = LocalTestEnv(now: DateTime.now());
      final plugin = FlutterLocalNotificationsPlugin();
      final gateway = LocalNotificationsGateway(plugin);
      final scheduler = ReminderScheduler(
        subscriptions: env.subscriptions,
        settings: DriftDeviceSettingsStore(env.db),
        gateway: gateway,
        clock: env.clock,
        renew: (_) async {},
      );
      try {
        await gateway.initialize((_) {});
        final permissionEnabled = await _ensureNotificationPermission(plugin);
        if (!permissionEnabled) {
          const reason =
              'Notification permission is disabled even after requesting '
              'provisional authorization (likely turned off manually in '
              'System Settings → Notifications → subtrack); skipping 60-pending '
              'assertions.';
          debugPrint(reason);
          markTestSkipped(reason);
          return;
        }

        await gateway.cancelAll();
        expect(await gateway.pendingCount(), 0);

        final account = await env.accounts.create(
          platformId: 'chatgpt',
          label: '工作号',
        );
        final first = LocalDate.fromDateTime(DateTime.now()).addDays(10);
        // 70 one-off subscriptions on consecutive days: far more than 60
        // distinct notification times.
        for (var i = 0; i < 70; i++) {
          final due = first.addDays(i);
          await env.subscriptions.upsert(
            SubscriptionDraft(
              accountId: account.id,
              planName: 'Plan $i',
              priceMinor: 100,
              currency: 'USD',
              cycle: BillingCycle.monthly,
              anchorDate: due,
              nextDueDate: due,
              autoRenew: false,
            ),
          );
        }

        await scheduler.rescheduleAll();
        final pending = await scheduler.pendingNotificationCount();
        expect(
          pending,
          maxScheduledNotifications,
          reason:
              'Expected OS to hold $maxScheduledNotifications pending '
              'notifications after scheduling 70 subscriptions.',
        );

        // A second reschedule replaces, never adds.
        await scheduler.rescheduleAll();
        final pendingAfterSecond = await scheduler.pendingNotificationCount();
        expect(pendingAfterSecond, maxScheduledNotifications);
        debugPrint(
          'Verified pending notifications cap: '
          'first=$pending, second=$pendingAfterSecond '
          '(expected $maxScheduledNotifications).',
        );
      } finally {
        await gateway.cancelAll();
        await scheduler.dispose();
        await env.dispose();
      }
    });
  });
}
