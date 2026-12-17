import '../domain/value_objects/money.dart';

/// Placeholder formatting until i18n/currency formatting lands (F2).
String formatMoney(Money money) {
  final major = money.priceMinor ~/ 100;
  final minor = (money.priceMinor % 100).toString().padLeft(2, '0');
  return '${money.currency} $major.$minor';
}

/// "今天到期" / "明天到期" / "N 天后到期" / "已过期 N 天" (docs/design/01 §2.2).
String formatDaysLeft(int daysLeft) => switch (daysLeft) {
  < 0 => '已过期 ${-daysLeft} 天',
  0 => '今天到期',
  1 => '明天到期',
  _ => '$daysLeft 天后到期',
};
