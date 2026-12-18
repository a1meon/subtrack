import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/quota_unit.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/reminder_settings.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/services/alert_level_rules.dart';
import 'package:subtrack/domain/services/cost_summary.dart';
import 'package:subtrack/domain/services/draft_validation.dart';
import 'package:subtrack/domain/services/due_date.dart';
import 'package:subtrack/domain/value_objects/alert_level.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reminders/reminder_planner.dart';

Subscription _sub({
  String id = 's-1',
  int? priceMinor = 2000,
  String? currency = 'USD',
  LocalDate? nextDueDate,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
  DataSource source = DataSource.manual,
  bool isBundled = false,
  String? bundledWith,
  bool noExpiry = false,
  QuotaUnit? quotaUnit,
  int? quotaUsed,
  int? quotaTotal,
  String? quotaCurrency,
}) {
  final due = nextDueDate ?? LocalDate(2026, 12, 20);
  return Subscription(
    id: id,
    accountId: 'acc-1',
    planName: 'Plan',
    priceMinor: priceMinor,
    currency: currency,
    cycle: BillingCycle.monthly,
    anchorDate: due,
    nextDueDate: due,
    autoRenew: autoRenew,
    status: status,
    source: source,
    isBundled: isBundled,
    bundledWith: bundledWith,
    noExpiry: noExpiry,
    quotaUnit: quotaUnit,
    quotaUsed: quotaUsed,
    quotaTotal: quotaTotal,
    quotaCurrency: quotaCurrency,
    localUpdatedAt: DateTime.utc(2026, 12, 17),
  );
}

void main() {
  group('PlatformCategory normalization (V2)', () {
    test('maps canonical V2 and legacy V1 values properly', () {
      expect(PlatformCategory.fromWire('ai_tools'), PlatformCategory.aiTools);
      expect(PlatformCategory.fromWire('ai'), PlatformCategory.aiTools);
      expect(PlatformCategory.fromWire('video'), PlatformCategory.video);
      expect(PlatformCategory.fromWire('music'), PlatformCategory.music);
      expect(PlatformCategory.fromWire('vpn'), PlatformCategory.vpn);
      expect(PlatformCategory.fromWire('storage'), PlatformCategory.other);
      expect(PlatformCategory.fromWire('other'), PlatformCategory.other);
      expect(PlatformCategory.fromWire(null), PlatformCategory.other);
      expect(PlatformCategory.fromWire('unknown'), PlatformCategory.other);
      expect(PlatformCategory.aiTools.wireValue, 'ai_tools');
    });
  });

  group('ReadChannel & QuotaUnit wire mappings', () {
    test('parses valid wire strings and rejects invalid ones', () {
      expect(ReadChannel.fromWire('sub_url'), ReadChannel.subUrl);
      expect(ReadChannel.fromWire('tpl_v2board'), ReadChannel.tplV2board);
      expect(ReadChannel.fromWire('tpl_sspanel'), ReadChannel.tplSspanel);
      expect(ReadChannel.fromWire('api_key'), ReadChannel.apiKey);
      expect(() => ReadChannel.fromWire('https://bad'), throwsFormatException);

      expect(QuotaUnit.fromWire('bytes'), QuotaUnit.bytes);
      expect(QuotaUnit.fromWire('balance_minor'), QuotaUnit.balanceMinor);
      expect(QuotaUnit.fromWire('credits'), QuotaUnit.credits);
      expect(() => QuotaUnit.fromWire('gb'), throwsFormatException);
    });
  });

  group('Monthly cost summary V2 rules (isBundled & noExpiry)', () {
    test(
      'excludes isBundled and noExpiry subscriptions from monthly totals',
      () {
        final normal = _sub(id: 'normal', priceMinor: 2000, currency: 'USD');
        final bundled = _sub(
          id: 'bundled',
          priceMinor: 1500,
          currency: 'CNY',
          isBundled: true,
          bundledWith: '88VIP',
        );
        final permanentPack = _sub(
          id: 'pack',
          priceMinor: 9900,
          currency: 'CNY',
          noExpiry: true,
          quotaUnit: QuotaUnit.bytes,
          quotaUsed: 100,
          quotaTotal: 1000,
        );
        final apiBalance = _sub(
          id: 'deepseek',
          priceMinor: null,
          currency: null,
          source: DataSource.apiKey,
          noExpiry: true,
          quotaUnit: QuotaUnit.balanceMinor,
          quotaTotal: 12345,
          quotaCurrency: 'CNY',
        );

        expect(countsTowardsMonthlyTotal(normal), isTrue);
        expect(countsTowardsMonthlyTotal(bundled), isFalse);
        expect(countsTowardsMonthlyTotal(permanentPack), isFalse);
        expect(countsTowardsMonthlyTotal(apiBalance), isFalse);
        expect(monthlyCostOf(permanentPack), isNull);
        expect(monthlyCostOf(apiBalance), isNull);

        final totals = summarizeMonthly([
          normal,
          bundled,
          permanentPack,
          apiBalance,
        ]);
        expect(totals, hasLength(1));
        expect(totals.first.total.currency, 'USD');
        expect(totals.first.total.priceMinor, 2000);
        expect(totals.first.subscriptionCount, 1);
      },
    );
  });

  group(
    'noExpiry & isBundled behavior in rollOver, alertLevel, and reminders',
    () {
      test(
        'noExpiry skips rollOver and alert danger, and skips due reminders',
        () {
          final today = LocalDate(2026, 12, 25);
          final pack = _sub(
            id: 'pack',
            nextDueDate: LocalDate(2026, 12, 1),
            autoRenew: false,
            noExpiry: true,
          );

          // rollOver does not mark expired or advance due date.
          expect(identical(rollOver(pack, today), pack), isTrue);
          // alertLevel is ok (not danger/overdue).
          expect(alertLevelFor(pack, today), AlertLevel.ok);

          // Reminders are skipped for noExpiry, but kept for isBundled!
          final bundled = _sub(
            id: 'bundled',
            nextDueDate: LocalDate(2026, 12, 28),
            isBundled: true,
            bundledWith: '88VIP',
          );
          final planned = planReminders(
            subscriptions: [pack, bundled],
            settings: const ReminderSettings(offsets: [3, 1]),
            now: DateTime(2026, 12, 20, 8),
          );
          expect(planned, isNotEmpty);
          expect(
            planned.every((p) => p.subscriptionIds.contains('bundled')),
            isTrue,
          );
          expect(
            planned.any((p) => p.subscriptionIds.contains('pack')),
            isFalse,
          );
        },
      );
    },
  );

  group('Quota 4-tuple & bundledWith validation', () {
    test('validateDraft enforces V2 constraints matching 0002 SQL', () {
      SubscriptionDraft base({
        String? bundledWith,
        QuotaUnit? quotaUnit,
        int? quotaUsed,
        int? quotaTotal,
        String? quotaCurrency,
      }) => SubscriptionDraft(
        accountId: 'acc-1',
        priceMinor: 0,
        currency: 'CNY',
        cycle: BillingCycle.monthly,
        anchorDate: LocalDate(2026, 12, 17),
        bundledWith: bundledWith,
        quotaUnit: quotaUnit,
        quotaUsed: quotaUsed,
        quotaTotal: quotaTotal,
        quotaCurrency: quotaCurrency,
      );

      expect(
        validateDraft(
          base(
            bundledWith: '88VIP',
            quotaUnit: QuotaUnit.bytes,
            quotaUsed: 0,
            quotaTotal: 500,
          ),
        ),
        isEmpty,
      );
      expect(
        validateDraft(
          base(
            quotaUnit: QuotaUnit.balanceMinor,
            quotaTotal: 1234,
            quotaCurrency: 'USD',
          ),
        ),
        isEmpty,
      );
      expect(validateDraft(base(bundledWith: 'x' * 101)), isNotEmpty);
      expect(validateDraft(base(quotaUsed: 10)), isNotEmpty);
      expect(
        validateDraft(base(quotaUnit: QuotaUnit.balanceMinor, quotaTotal: 10)),
        isNotEmpty,
      );
      expect(
        validateDraft(
          base(
            quotaUnit: QuotaUnit.bytes,
            quotaTotal: 10,
            quotaCurrency: 'CNY',
          ),
        ),
        isNotEmpty,
      );
      expect(
        validateDraft(base(quotaUnit: QuotaUnit.credits, quotaUsed: -1)),
        isNotEmpty,
      );
    });
  });
}
