import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/reminder_settings.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_view.dart';
import 'package:subtrack/domain/value_objects/alert_level.dart';
import 'package:subtrack/reminders/reminder_planner.dart';
import 'package:subtrack/reminders/reminder_text.dart';

import '../data/local/local_test_env.dart' show chatgpt;
import '../support/factories.dart';

SubscriptionView view(Subscription s, String label) => SubscriptionView(
  subscription: s,
  platform: chatgpt,
  account: Account(
    id: s.accountId,
    platformId: 'chatgpt',
    label: label,
    sessionKey: 'k',
    localUpdatedAt: DateTime.utc(2026),
  ),
  daysLeft: 0,
  alertLevel: AlertLevel.ok,
  monthlyCostMinor: null,
);

void main() {
  final now = DateTime(2026, 12, 17, 10);

  NotificationText textFor(List<Subscription> subs, List<int> offsets) {
    final n = planNotifications(
      subscriptions: subs,
      settings: ReminderSettings(offsets: offsets),
      now: now,
    ).first;
    return notificationText(n, {for (final s in subs) s.id: view(s, '工作号')});
  }

  test('3 days before, auto-renew on', () {
    final t = textFor([sub(nextDueDate: d('2027-01-03'))], [3]);
    expect(t.title, 'ChatGPT · 工作号 3 天后续费');
    expect(t.body, 'Plus 套餐 USD 20.00，1月3日扣费。');
  });

  test('1 day before and due day', () {
    expect(textFor([sub(nextDueDate: d('2027-01-03'))], [1]), (
      title: 'ChatGPT · 工作号 明天续费',
      body: 'Plus 套餐 USD 20.00，记得确认是否继续。',
    ));
    expect(textFor([sub(nextDueDate: d('2027-01-03'))], [0]), (
      title: 'ChatGPT · 工作号 今天到期',
      body: 'Plus 套餐 USD 20.00。',
    ));
  });

  test('auto-renew off', () {
    expect(
      textFor([sub(nextDueDate: d('2027-01-03'), autoRenew: false)], [3]),
      (title: 'ChatGPT · 工作号 3 天后到期', body: '这个订阅没有开自动续费，如需继续请手动续费。'),
    );
  });

  test('unknown price is left out', () {
    final t = textFor(
      [sub(nextDueDate: d('2027-01-03'), priceMinor: null, currency: null)],
      [3],
    );
    expect(t.body, 'Plus 套餐，1月3日扣费。');
  });

  test('merged notification', () {
    final t = textFor(
      [
        sub(id: 'a', nextDueDate: d('2026-12-25')),
        sub(id: 'b', nextDueDate: d('2026-12-25'), priceMinor: 4000),
      ],
      [0],
    );
    expect(t.title, '今天有 2 个订阅即将到期');
    expect(t.body, '共 USD 60.00：ChatGPT · 工作号、ChatGPT · 工作号');
  });
}
