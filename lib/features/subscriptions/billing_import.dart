import '../../domain/entities/platform.dart';
import '../../domain/value_objects/local_date.dart';
import '../../shared/format.dart';
import 'subscription_form_model.dart';

/// Only static billing addresses are allowed. A browser session is never
/// imported. No account IDs, credentials or subscription data go in the URL.
Uri? billingPage(Platform platform) {
  if (platform.isCustom) return null;
  const destinations = {
    'chatgpt': 'https://chatgpt.com/#settings/Billing',
    'claude': 'https://claude.ai/settings/billing',
    'netflix': 'https://www.netflix.com/billingactivity',
    'spotify': 'https://www.spotify.com/account/subscription/',
    'youtube_premium': 'https://www.youtube.com/paid_memberships',
    'github_copilot': 'https://github.com/settings/billing',
    'microsoft_365': 'https://account.microsoft.com/services',
  };
  final target = destinations[platform.id];
  return target == null ? null : Uri.parse(target);
}

typedef Charge = ({int minor, String currency});

/// Narrow parser for a *single* visible bill or renewal notice. Do not keep
/// the source. Distinct, conflicting values are intentionally not resolved.
class BillingImport {
  const BillingImport._(this.charge, this.cycle, this.due, this.plan);
  final Charge? charge;
  final CyclePreset? cycle;
  final LocalDate? due;
  final String? plan;

  static const _months = [
    'jan',
    'feb',
    'mar',
    'apr',
    'may',
    'jun',
    'jul',
    'aug',
    'sep',
    'oct',
    'nov',
    'dec',
  ];
  static final _date = RegExp(
    r'\b(20\d\d)[年./-]\s*(\d{1,2})[月./-]\s*(\d{1,2})(?!\d)|'
    r'\b([a-z]{3,9})\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(20\d{2})\b|'
    r'\b(\d{1,2})\s+([a-z]{3,9})\.?,?\s+(20\d{2})\b',
  );
  static final _renew = RegExp(
    r'(?:下(?:一)?(?:次|期|个)?\s*(?:自动)?(?:续订|缴费|续费|扣费|账单|付款|扣款|收费)|'
    r'(?:自动)?续费(?:日期|日|时间)|(?:将)?于(?=.{0,20}(?:续订|续费|扣费|扣款))|'
    r'(?:auto[- ]?)?renew(?:s|al|ing)?\b|next\s+(?:billing|payment|charge|invoice|bill)|'
    r'(?:will|to) be (?:billed|charged))',
  );
  static const _units = r'us\$|hk\$|usd|cny|rmb|eur|gbp|hkd|jpy|[$€£￥¥]';
  static const _number = r'\d{1,7}(?:,\d{3})*(?:\.\d{1,2})?';
  static final _price = RegExp(
    '(?<![a-z0-9.,-])($_units)\\s*($_number)(?![\\d.,])|'
    '(?<![a-z0-9.,-])($_number)\\s*($_units|元)(?![a-z])',
  );
  static final _cycles = {
    CyclePreset.month: RegExp(
      r'每(?:个)?月|包月|月付|月度|/\s*月|\bmonthly\b|(?:/|per\s+|each\s+|every\s+)\s*(?:month|mo)\b',
    ),
    CyclePreset.quarter: RegExp(
      r'每季|季付|季度|每\s*(?:三|3)\s*个?月|/\s*季|\bquarterly\b|(?:/|per\s+|every\s+)\s*(?:quarter|3 months)\b',
    ),
    CyclePreset.year: RegExp(
      r'每年|包年|年付|年度|/\s*年|\b(?:annual(?:ly)?|yearly)\b|(?:/|per\s+|each\s+|every\s+)\s*(?:year|yr)\b',
    ),
  };

  static BillingImport? parse(String raw, Platform platform, LocalDate today) {
    if (raw.length > 12000 || raw.trim().isEmpty) return null;
    final text = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[\s\u200b]+'), ' ')
        .trim();
    if (RegExp(
      r'://|access_token|refresh_token|auth_code|bearer\s|token_hash|password|验证码|one.time code|sign in|已取消|不再续|cancelled|canceled|will not renew|refund|退款',
    ).hasMatch(text)) {
      return null;
    }
    final prices = <Charge>{};
    final dates = <LocalDate>{};
    final plans = <String>{};
    final cycles = <CyclePreset>{};
    final brands = {
      'chatgpt',
      'claude',
      'spotify',
      'netflix',
      'cursor',
      'notion',
      'midjourney',
    };
    if (brands.any(
      (b) => b != platform.id && RegExp('\\b$b\\b').hasMatch(text),
    )) {
      return null;
    }
    for (final m in _price.allMatches(text)) {
      final symbol = m[1] ?? m[4]!;
      final curr = switch (symbol) {
        r'$' || r'us$' => 'USD',
        r'hk$' => 'HKD',
        '¥' || '￥' || '元' || 'rmb' => 'CNY',
        '€' => 'EUR',
        '£' => 'GBP',
        _ => symbol.toUpperCase(),
      };
      if (!supportedCurrencies.contains(curr)) continue;
      final number = (m[2] ?? m[3]!).replaceAll(',', '');
      final minor = parseAmountToMinor(number, curr);
      if (minor != null && minor > 0 && minor <= 999999999) {
        prices.add((minor: minor, currency: curr));
      }
    }
    for (final label in _renew.allMatches(text)) {
      final tail = text.substring(label.end);
      final match = _date.firstMatch(
        tail.length > 68 ? tail.substring(0, 68) : tail,
      );
      if (match == null ||
          match.start > 36 ||
          RegExp(r'invoice date|last payment|paid on|开票|已支付')
              .hasMatch(tail.substring(0, match.start))) {
        continue;
      }
      final y = int.parse(match[1] ?? match[6] ?? match[9]!);
      final m = match[2] != null
          ? int.parse(match[2]!)
          : _months.indexOf((match[4] ?? match[8]!).substring(0, 3)) + 1;
      final d = int.parse(match[3] ?? match[5] ?? match[7]!);
      final date = LocalDate(y, m, d);
      if (date.year == y &&
          date.month == m &&
          date.day == d &&
          !date.isBefore(today)) {
        dates.add(date);
      }
    }
    for (final e in _cycles.entries) {
      if (e.value.hasMatch(text)) cycles.add(e.key);
    }
    for (final preset in platform.planPresets) {
      final name = preset.planName.trim();
      if (name.isNotEmpty &&
          RegExp(
            '(?<![a-z0-9])${RegExp.escape(name.toLowerCase())}(?![a-z0-9])',
          ).hasMatch(text)) {
        plans.add(name);
      }
    }
    if (prices.length > 1 ||
        dates.length > 1 ||
        cycles.length > 1 ||
        plans.length > 1) {
      return null;
    }
    if (prices.isEmpty && dates.isEmpty) return null;
    if (dates.isEmpty && cycles.isEmpty && plans.isEmpty) return null;
    return BillingImport._(
      prices.firstOrNull,
      cycles.firstOrNull,
      dates.firstOrNull,
      plans.firstOrNull,
    );
  }

  void apply(SubscriptionFormModel model) {
    if (charge case final value?) {
      model.currency = value.currency;
      model.priceText = minorToInput(value.minor, value.currency);
      model.isBundled = false;
      model.bundledWith = '';
    }
    if (plan != null) model.planName = plan!;
    if (cycle != null) model.preset = cycle!;
    if (due != null) {
      model.noExpiry = false;
      model.dateMode = DateMode.due;
      model.dueDate = due!;
    }
  }
}
