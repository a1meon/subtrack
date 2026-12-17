// Acceptance check for the 60-pending limit (§8) with the real
// flutter_local_notifications plugin on macOS / iOS:
//
//   flutter test integration_test/pending_notifications_test.dart -d macos
//
// Needs notification permission for the app (granted once by hand; the
// test does not ask, so it cannot hang on a dialog). It cancels all pending
// notifications of the app before and after, so do not run it on a device
// whose real reminders you want to keep (they come back on the next
// launch / resume anyway).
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the OS holds at most 60 pending reminders', (tester) async {
    await tester.runAsync(() async {
      final env = LocalTestEnv(now: DateTime.now());
      final gateway = LocalNotificationsGateway();
      final scheduler = ReminderScheduler(
        subscriptions: env.subscriptions,
        settings: DriftDeviceSettingsStore(env.db),
        gateway: gateway,
        clock: env.clock,
        renew: (_) async {},
      );
      try {
        await gateway.initialize((_) {});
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
              '0 usually means the app has no notification permission '
              '(System Settings → Notifications → subtrack)',
        );

        // A second reschedule replaces, never adds.
        await scheduler.rescheduleAll();
        expect(
          await scheduler.pendingNotificationCount(),
          maxScheduledNotifications,
        );
      } finally {
        await gateway.cancelAll();
        await scheduler.dispose();
        await env.dispose();
      }
    });
  });
}
