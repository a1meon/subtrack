import '../domain/value_objects/billing_cycle.dart';
import '../domain/value_objects/cycle_unit.dart';
import '../domain/value_objects/local_date.dart';
import '../domain/value_objects/money.dart';

// Display formatting (zh-CN). No `intl` dependency: phase one only needs
// Chinese copy and a handful of currencies (docs/design/01 §3, 02 §1–3).

/// Currencies offered in the form's currency picker, most common first.
const supportedCurrencies = ['CNY', 'USD', 'EUR', 'GBP', 'JPY', 'HKD'];

const _symbols = {
  'CNY': '¥',
  'USD': r'$',
  'EUR': '€',
  'GBP': '£',
  'JPY': 'JP¥',
  'HKD': r'HK$',
};

const _names = {
  'CNY': '人民币',
  'USD': '美元',
  'EUR': '欧元',
  'GBP': '英镑',
  'JPY': '日元',
  'HKD': '港元',
};

/// Short symbol, e.g. `$`, `¥`; unknown codes fall back to the code.
String currencySymbol(String currency) => _symbols[currency] ?? currency;

/// Full Chinese name for screen readers ("美元"); amounts are read with
/// the currency name, never the symbol (docs/design/01 §9).
String currencyName(String currency) => _names[currency] ?? currency;

/// Digits after the decimal point (ISO 4217 minor unit).
int currencyDecimals(String currency) => currency == 'JPY' ? 0 : 2;

int _factor(String currency) => currencyDecimals(currency) == 0 ? 1 : 100;

String _groupThousands(int value) {
  final digits = value.abs().toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// Amount without symbol: `1,234.50` (or `1,235` with [wholeUnits]).
String formatAmount(Money money, {bool wholeUnits = false}) {
  final factor = _factor(money.currency);
  final negative = money.priceMinor < 0;
  final abs = money.priceMinor.abs();
  final sign = negative ? '-' : '';
  if (factor == 1) return '$sign${_groupThousands(abs)}';
  if (wholeUnits) return '$sign${_groupThousands((abs / factor).round())}';
  final major = abs ~/ factor;
  final minor = (abs % factor).toString().padLeft(2, '0');
  return '$sign${_groupThousands(major)}.$minor';
}

/// `$20.00`, `¥1,234.50`; [wholeUnits] drops the decimals (`¥5,868`).
String formatMoney(Money money, {bool wholeUnits = false}) {
  final amount = formatAmount(money, wholeUnits: wholeUnits);
  final symbol = currencySymbol(money.currency);
  return amount.startsWith('-')
      ? '-$symbol${amount.substring(1)}'
      : '$symbol$amount';
}

/// "20 美元" / "1,234.50 人民币" for semantics labels.
String spokenMoney(Money money) =>
    '${formatAmount(money)} ${currencyName(money.currency)}';

/// Parses user input like `1,234.5` into minor units; null when invalid
/// or negative, or with more decimals than [currency] allows.
int? parseAmountToMinor(String input, String currency) {
  final cleaned = input.replaceAll(',', '').replaceAll(' ', '').trim();
  if (cleaned.isEmpty) return null;
  final decimals = currencyDecimals(currency);
  final pattern = decimals == 0
      ? RegExp(r'^\d+$')
      : RegExp(r'^(\d+)(?:\.(\d{0,2}))?$');
  final match = pattern.firstMatch(cleaned);
  if (match == null) return null;
  if (decimals == 0) return int.tryParse(cleaned);
  final major = int.tryParse(match.group(1)!);
  if (major == null) return null;
  final minor = (match.group(2) ?? '').padRight(2, '0');
  return major * 100 + int.parse(minor);
}

/// Minor units back to an editable string: `20.00` → `20`, `19.90` → `19.9`.
String minorToInput(int minor, String currency) {
  if (currencyDecimals(currency) == 0) return '$minor';
  final major = minor ~/ 100;
  final rest = minor % 100;
  if (rest == 0) return '$major';
  final frac = rest.toString().padLeft(2, '0').replaceFirst(RegExp(r'0$'), '');
  return '$major.$frac';
}

const _weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

/// `周日` for [date].
String formatWeekday(LocalDate date) =>
    _weekdays[date.toLocalDateTime().weekday - 1];

/// `1月3日`; adds the year when it differs from [today]'s.
String formatMonthDay(LocalDate date, {LocalDate? today}) {
  final md = '${date.month}月${date.day}日';
  if (today != null && today.year != date.year) return '${date.year}年$md';
  return md;
}

/// `2027年1月17日（周日）`.
String formatFullDate(LocalDate date) =>
    '${date.year}年${date.month}月${date.day}日（${formatWeekday(date)}）';

/// "今天" / "明天" / "昨天" / `1月3日`.
String formatRelativeDay(LocalDate date, LocalDate today) =>
    switch (today.daysUntil(date)) {
      0 => '今天',
      1 => '明天',
      -1 => '昨天',
      _ => formatMonthDay(date, today: today),
    };

/// "今天到期" / "明天到期" / "N 天后到期" / "已过期 N 天" (01 §2.2).
String formatDaysLeft(int daysLeft) => switch (daysLeft) {
  < 0 => '已过期 ${-daysLeft} 天',
  0 => '今天到期',
  1 => '明天到期',
  _ => '$daysLeft 天后到期',
};

/// Short relative form: "今天" / "明天" / "3 天后" / "已过期 2 天".
String formatDaysLeftShort(int daysLeft) => switch (daysLeft) {
  < 0 => '已过期 ${-daysLeft} 天',
  0 => '今天',
  1 => '明天',
  _ => '$daysLeft 天后',
};

/// `DaysBadge` text (02 §3): "已过期 2 天" / "今天" / "明天" / "3 天";
/// more than 60 days shows the date ("3月2日").
String formatBadgeDays(int daysLeft, LocalDate due, LocalDate today) =>
    switch (daysLeft) {
      < 0 => '已过期 ${-daysLeft} 天',
      0 => '今天',
      1 => '明天',
      > 60 => formatMonthDay(due, today: today),
      _ => '$daysLeft 天',
    };

/// "每月" / "每年" / "每季" / "每周" / "每 2 周" / "每 10 天".
String formatCycle(BillingCycle cycle) {
  final unit = cycle.unit;
  final n = cycle.count;
  if (unit == CycleUnit.month && n == 3) return '每季';
  if (unit == CycleUnit.month && n == 6) return '每半年';
  final name = switch (unit) {
    CycleUnit.day => '天',
    CycleUnit.week => '周',
    CycleUnit.month => '月',
    CycleUnit.year => '年',
  };
  return n == 1 ? '每$name' : '每 $n ${unit == CycleUnit.month ? '个月' : name}';
}

/// Short "/月" style suffix for a price: "/ 月", "/ 年", "/ 3 个月".
String formatPerCycle(BillingCycle cycle) {
  final name = switch (cycle.unit) {
    CycleUnit.day => '天',
    CycleUnit.week => '周',
    CycleUnit.month => cycle.count == 1 ? '月' : '个月',
    CycleUnit.year => '年',
  };
  return cycle.count == 1 ? '/ $name' : '/ ${cycle.count} $name';
}

/// "09:00".
String formatTimeOfDay(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

/// "今天 09:12" / "12月2日 09:12" for timestamps like `lastReadAt`.
///
/// Converts [at] to local time before formatting so UTC timestamps from
/// storage always display in the device's wall clock.
String formatTimestamp(DateTime at, LocalDate today) {
  final local = at.toLocal();
  final date = LocalDate.fromDateTime(local);
  return '${formatRelativeDay(date, today)} ${formatTimeOfDay(local.hour, local.minute)}';
}
