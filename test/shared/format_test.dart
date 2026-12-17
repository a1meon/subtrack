import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/domain/value_objects/money.dart';
import 'package:subtrack/shared/format.dart';

void main() {
  group('money', () {
    test('symbols, grouping and decimals', () {
      expect(
        formatMoney(const Money(priceMinor: 2000, currency: 'USD')),
        r'$20.00',
      );
      expect(
        formatMoney(const Money(priceMinor: 123456789, currency: 'CNY')),
        '¥1,234,567.89',
      );
      expect(
        formatMoney(const Money(priceMinor: 1500, currency: 'JPY')),
        'JP¥1,500',
      );
      expect(
        formatMoney(
          const Money(priceMinor: 586850, currency: 'CNY'),
          wholeUnits: true,
        ),
        '¥5,869',
      );
      expect(
        formatMoney(const Money(priceMinor: 100, currency: 'XYZ')),
        'XYZ1.00',
      );
    });

    test('spoken uses the currency name, not the symbol', () {
      expect(
        spokenMoney(const Money(priceMinor: 2000, currency: 'USD')),
        '20.00 美元',
      );
    });

    test('parseAmountToMinor', () {
      expect(parseAmountToMinor('20', 'USD'), 2000);
      expect(parseAmountToMinor('19.9', 'USD'), 1990);
      expect(parseAmountToMinor('1,234.56', 'CNY'), 123456);
      expect(parseAmountToMinor('1.234', 'USD'), isNull);
      expect(parseAmountToMinor('-3', 'USD'), isNull);
      expect(parseAmountToMinor('abc', 'USD'), isNull);
      expect(parseAmountToMinor('', 'USD'), isNull);
      expect(parseAmountToMinor('1500', 'JPY'), 1500);
      expect(parseAmountToMinor('15.5', 'JPY'), isNull);
    });

    test('minorToInput round-trips', () {
      expect(minorToInput(2000, 'USD'), '20');
      expect(minorToInput(1990, 'USD'), '19.9');
      expect(minorToInput(1905, 'USD'), '19.05');
    });
  });

  group('days and dates', () {
    final today = LocalDate(2026, 12, 17);
    test('badge text', () {
      expect(formatBadgeDays(-2, today.addDays(-2), today), '已过期 2 天');
      expect(formatBadgeDays(0, today, today), '今天');
      expect(formatBadgeDays(1, today.addDays(1), today), '明天');
      expect(formatBadgeDays(23, today.addDays(23), today), '23 天');
      expect(formatBadgeDays(75, today.addDays(75), today), '2027年3月2日');
    });

    test('long form', () {
      expect(formatDaysLeft(3), '3 天后到期');
      expect(formatDaysLeft(-1), '已过期 1 天');
      expect(formatFullDate(LocalDate(2027, 1, 17)), '2027年1月17日（周日）');
      expect(formatRelativeDay(today.addDays(1), today), '明天');
    });

    test('cycles', () {
      expect(formatCycle(BillingCycle.monthly), '每月');
      expect(formatCycle(BillingCycle.quarterly), '每季');
      expect(formatCycle(BillingCycle.yearly), '每年');
      expect(
        formatCycle(const BillingCycle(unit: CycleUnit.day, count: 10)),
        '每 10 天',
      );
      expect(
        formatCycle(const BillingCycle(unit: CycleUnit.month, count: 2)),
        '每 2 个月',
      );
      expect(formatPerCycle(BillingCycle.monthly), '/ 月');
    });

    test('formatTimestamp converts UTC instants to local time', () {
      final localSameDay = DateTime(2026, 12, 17, 9, 12);
      expect(formatTimestamp(localSameDay, today), '今天 09:12');
      expect(formatTimestamp(localSameDay.toUtc(), today), '今天 09:12');

      final localYesterday = DateTime(2026, 12, 16, 23, 45);
      expect(formatTimestamp(localYesterday.toUtc(), today), '昨天 23:45');

      final localEarlier = DateTime(2026, 12, 2, 8, 5);
      expect(formatTimestamp(localEarlier.toUtc(), today), '12月2日 08:05');

      final utcInstant = DateTime.utc(2026, 12, 17, 1, 5);
      final expectedLocal = utcInstant.toLocal();
      final expectedDate = LocalDate.fromDateTime(expectedLocal);
      expect(
        formatTimestamp(utcInstant, today),
        '${formatRelativeDay(expectedDate, today)} '
        '${formatTimeOfDay(expectedLocal.hour, expectedLocal.minute)}',
      );
    });
  });
}
