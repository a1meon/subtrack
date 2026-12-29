import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/platform_catalog_loader.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/features/subscriptions/billing_import.dart';
import 'package:subtrack/features/subscriptions/subscription_form_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Platform chat;
  final today = LocalDate(2026, 12, 21);
  BillingImport? parse(String s) => BillingImport.parse(s, chat, today);
  setUpAll(() async {
    chat = (await const PlatformCatalogLoader().load(rootBundle))
        .firstWhere((p) => p.platformId == 'chatgpt')
        .toPlatform();
  });
  test('read the visible plan, not the catalog price', () {
    final bill = parse(
      'ChatGPT Plus\nUSD 21.45 / month\nYour plan auto-renews on January 23, 2027',
    )!;
    final model = SubscriptionFormModel(today: today)..note = 'untouched';
    bill.apply(model);
    expect(model.priceMinor, 2145);
    expect(model.currency, 'USD');
    expect(model.planName, 'Plus');
    expect(model.dueDate, LocalDate(2027, 1, 23));
    expect(model.note, 'untouched');
    expect(model.preset, CyclePreset.month);
    expect(
      billingPage(chat).toString(),
      'https://chatgpt.com/#settings/Billing',
    );
    expect(billingPage(chat.copyWith(isCustom: true)), isNull);
  });
  test('Chinese notice, English day first, calendar validation', () {
    final bill = parse('下次扣费日：2028年2月29日\n年付 1,029.50 元')!;
    expect(bill.charge, (minor: 102950, currency: 'CNY'));
    expect(bill.due, LocalDate(2028, 2, 29));
    expect(bill.cycle, CyclePreset.year);
    expect(
      parse('Next payment: 11 Jan 2027  HKD 65 quarterly')!.due,
      LocalDate(2027, 1, 11),
    );
    expect(parse('月付 20 元 下次扣费 2027-02-30')!.due, isNull);
    expect(parse('月付 20 元 付款日期 2027-03-05')!.due, isNull);
    expect(parse('月付 20 元 续费日期 2025-03-05')!.due, isNull);
  });
  test('ambiguous, foreign, credential and unrelated text ignored', () {
    for (final text in [
      r'$20 /month or $200 /year',
      'Pro USD 20 USD 30',
      'Next payment: 2027-01-05 Next payment: 2027-02-07',
      'Claude Pro USD 20/month',
      'Code 123456',
      'https://example.invalid/?token=test USD 25/month',
      'bearer fixture USD 20 /month',
      'chatgpt canceled USD 5/month',
      'USD 20',
      '不明账单',
    ]) {
      expect(parse(text), isNull, reason: text);
    }
  });
}
