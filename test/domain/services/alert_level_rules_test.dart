import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/services/alert_level_rules.dart';
import 'package:subtrack/domain/value_objects/alert_level.dart';
import 'package:subtrack/domain/value_objects/alert_thresholds.dart';

import '../../support/factories.dart';

void main() {
  final today = d('2026-12-17');

  AlertLevel level(int daysLeft, {bool autoRenew = true}) => alertLevelFor(
    sub(nextDueDate: today.addDays(daysLeft), autoRenew: autoRenew),
    today,
  );

  test('default thresholds: red ≤ 3, yellow 4–7, green > 7', () {
    expect(level(-5), AlertLevel.danger);
    expect(level(-1), AlertLevel.danger);
    expect(level(0), AlertLevel.danger);
    expect(level(3), AlertLevel.danger);
    expect(level(4), AlertLevel.warning);
    expect(level(7), AlertLevel.warning);
    expect(level(8), AlertLevel.ok);
    expect(level(400), AlertLevel.ok);
  });

  test('paused is muted whatever the date', () {
    for (final days in [-100, 0, 2, 30]) {
      expect(
        alertLevelFor(
          sub(
            nextDueDate: today.addDays(days),
            status: SubscriptionStatus.paused,
          ),
          today,
        ),
        AlertLevel.muted,
      );
    }
  });

  test('auto-renew off: red until 30 days overdue, then muted', () {
    expect(level(2, autoRenew: false), AlertLevel.danger);
    expect(level(-30, autoRenew: false), AlertLevel.danger);
    expect(level(-31, autoRenew: false), AlertLevel.muted);
    // With auto-renew on, a long-overdue row stays red.
    expect(level(-31), AlertLevel.danger);
  });

  test('expired status with auto-renew off follows the same rule', () {
    final s = sub(
      nextDueDate: today.addDays(-40),
      autoRenew: false,
      status: SubscriptionStatus.expired,
    );
    expect(alertLevelFor(s, today), AlertLevel.muted);
  });

  test('custom thresholds', () {
    const t = AlertThresholds(dangerDays: 1, warningDays: 14);
    AlertLevel at(int days) => alertLevelFor(
      sub(nextDueDate: today.addDays(days)),
      today,
      thresholds: t,
    );
    expect(at(1), AlertLevel.danger);
    expect(at(2), AlertLevel.warning);
    expect(at(14), AlertLevel.warning);
    expect(at(15), AlertLevel.ok);
  });

  test('crosses the year boundary by calendar days', () {
    final dec31 = d('2026-12-31');
    expect(
      alertLevelFor(sub(nextDueDate: d('2027-01-03')), dec31),
      AlertLevel.danger,
    );
    expect(
      alertLevelFor(sub(nextDueDate: d('2027-01-04')), dec31),
      AlertLevel.warning,
    );
  });
}
