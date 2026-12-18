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
    expect(t.body, 'Plus 套餐 \$20.00，1月3日扣费。');
  });

  test('1 day before and due day', () {
    expect(textFor([sub(nextDueDate: d('2027-01-03'))], [1]), (
      title: 'ChatGPT · 工作号 明天续费',
      body: 'Plus 套餐 \$20.00，记得确认是否继续。',
    ));
    expect(textFor([sub(nextDueDate: d('2027-01-03'))], [0]), (
      title: 'ChatGPT · 工作号 今天到期',
      body: 'Plus 套餐 \$20.00。',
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
    expect(t.body, '共 \$60.00：ChatGPT · 工作号、ChatGPT · 工作号');
  });

  test('merged notification with bundled item omits bundled amount', () {
    for (final bundledPrice in [0, 19800]) {
      final t = textFor(
        [
          sub(
            id: 'bundled',
            nextDueDate: d('2026-12-25'),
            priceMinor: bundledPrice,
            currency: 'CNY',
            isBundled: true,
            bundledWith: '淘宝 88VIP',
          ),
          sub(
            id: 'paid',
            nextDueDate: d('2026-12-25'),
            priceMinor: 2000,
            currency: 'USD',
          ),
        ],
        [1],
      );
      expect(t.title, '明天有 2 个订阅即将到期');
      expect(t.body, '共 \$20.00：ChatGPT · 工作号、ChatGPT · 工作号');
      expect(t.body, isNot(contains('¥')));
    }
  });

  test('merged notification of all bundled items renders no fake total', () {
    final t = textFor(
      [
        sub(
          id: 'b1',
          nextDueDate: d('2026-12-25'),
          priceMinor: 0,
          currency: 'CNY',
          isBundled: true,
        ),
        sub(
          id: 'b2',
          nextDueDate: d('2026-12-25'),
          priceMinor: 12800,
          currency: 'CNY',
          isBundled: true,
        ),
      ],
      [0],
    );
    expect(t.title, '今天有 2 个订阅即将到期');
    expect(t.body, 'ChatGPT · 工作号、ChatGPT · 工作号');
    expect(t.body, isNot(contains('共 ')));
    expect(t.body, isNot(contains('¥0.00')));
  });

  test('single bundled notification avoids fake charge wording and price', () {
    final withSource = textFor(
      [
        sub(
          nextDueDate: d('2027-01-03'),
          priceMinor: 19800,
          currency: 'CNY',
          isBundled: true,
          bundledWith: '淘宝 88VIP',
        ),
      ],
      [3],
    );
    expect(withSource.title, 'ChatGPT · 工作号 3 天后到期');
    expect(withSource.body, '随 淘宝 88VIP 附赠，不单独扣费，1月3日到期。');
    expect(withSource.body, isNot(contains('¥')));

    final withoutSource = textFor(
      [
        sub(
          nextDueDate: d('2027-01-03'),
          priceMinor: 0,
          currency: 'CNY',
          isBundled: true,
        ),
      ],
      [0],
    );
    expect(withoutSource.title, 'ChatGPT · 工作号 今天到期');
    expect(withoutSource.body, '联合权益附赠，不单独扣费，今天到期。');
  });
}
