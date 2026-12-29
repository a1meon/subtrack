import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_status.dart';
import 'package:subtrack/domain/value_objects/alert_level.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/features/subscriptions/subscription_form_model.dart';

void main() {
  final today = LocalDate(2026, 12, 17);

  test('start date + monthly: next due and two following (design example)', () {
    final m = SubscriptionFormModel(today: today)
      ..dateMode = DateMode.start
      ..startDate = LocalDate(2026, 9, 18);
    final p = m.preview(today);
    expect(p.next, LocalDate(2026, 12, 18));
    expect(p.daysLeft, 1);
    expect(p.following, [LocalDate(2027, 1, 18), LocalDate(2027, 2, 18)]);
    expect(p.level, AlertLevel.danger);
  });

  test('start 01-31 monthly clamps to month end', () {
    final m = SubscriptionFormModel(today: LocalDate(2027, 1, 31))
      ..dateMode = DateMode.start
      ..startDate = LocalDate(2027, 1, 31);
    final p = m.preview(LocalDate(2027, 2, 1));
    expect(p.next, LocalDate(2027, 2, 28));
    expect(p.following.first, LocalDate(2027, 3, 31));
  });

  test('past due date with auto-renew suggests the next one', () {
    final m = SubscriptionFormModel(today: today)
      ..dueDate = LocalDate(2026, 12, 3);
    expect(m.preview(today).suggested, LocalDate(2027, 1, 3));
    m.useSuggested(today);
    expect(m.dueDate, LocalDate(2027, 1, 3));
    expect(m.preview(today).suggested, isNull);

    final off = SubscriptionFormModel(today: today)
      ..dueDate = LocalDate(2026, 12, 3)
      ..autoRenew = false;
    expect(off.preview(today).suggested, isNull);
  });

  test('preview levels follow thresholds; paused is muted', () {
    final m = SubscriptionFormModel(today: today)..dueDate = today.addDays(6);
    expect(m.preview(today).level, AlertLevel.warning);
    m.dueDate = today.addDays(20);
    expect(m.preview(today).level, AlertLevel.ok);
    m.paused = true;
    expect(m.preview(today).level, AlertLevel.muted);
  });

  test('validation', () {
    final m = SubscriptionFormModel(today: today)..newAccount = true;
    // The note is optional; a blank one is filled in on save.
    expect(m.validate().keys, [FormFieldId.price]);
    m
      ..newAccountLabel = '工作号'
      ..priceText = '12.345';
    expect(m.validate(siblingLabels: ['工作号']).keys, [
      FormFieldId.accountLabel,
      FormFieldId.price,
    ]);
    m.priceText = '20';
    expect(m.validate(siblingLabels: ['个人']), isEmpty);
    m
      ..preset = CyclePreset.custom
      ..customCount = 0;
    expect(m.validate().keys, [FormFieldId.customCount]);
  });

  test('cycle presets map to billing cycles', () {
    final m = SubscriptionFormModel(today: today);
    m.preset = CyclePreset.quarter;
    expect(m.cycle, BillingCycle.quarterly);
    m
      ..preset = CyclePreset.custom
      ..customCount = 10
      ..customUnit = CycleUnit.day;
    expect(m.cycle, const BillingCycle(unit: CycleUnit.day, count: 10));
  });

  test('new draft marks entered fields as manual', () {
    final m = SubscriptionFormModel(today: today, currency: 'USD')
      ..planName = ' Plus '
      ..priceText = '20'
      ..dueDate = LocalDate(2027, 1, 3)
      ..useGlobalReminders = false
      ..offsets = {1, 3, 0};
    final d = m.toDraft(accountId: 'acc', today: today);
    expect(d.id, isNull);
    expect(d.planName, 'Plus');
    expect(d.priceMinor, 2000);
    expect(d.nextDueDate, LocalDate(2027, 1, 3));
    expect(d.anchorDate, LocalDate(2027, 1, 3));
    expect(d.reminderOffsets, [3, 1, 0]);
    expect(
      d.editedFields,
      containsAll(['planName', 'priceMinor', 'nextDueDate']),
    );
  });

  test(
    'edit: only changed fields; unchanged due keeps the original anchor',
    () {
      final original = Subscription(
        id: 's1',
        accountId: 'acc',
        planName: 'Plus',
        priceMinor: 2000,
        currency: 'USD',
        cycle: BillingCycle.monthly,
        anchorDate: LocalDate(2026, 1, 31),
        nextDueDate: LocalDate(2027, 2, 28),
        localUpdatedAt: DateTime(2026),
      );
      final m = SubscriptionFormModel.fromSubscription(original, today: today);
      expect(m.priceText, '20');
      expect(m.preset, CyclePreset.month);
      m.planName = 'Pro';
      final d = m.toDraft(accountId: 'acc', today: today);
      expect(d.id, 's1');
      expect(d.editedFields, {'planName'});
      expect(d.anchorDate, LocalDate(2026, 1, 31));
      expect(m.preview(today).following.first, LocalDate(2027, 3, 31));

      m.paused = true;
      expect(
        m.toDraft(accountId: 'acc', today: today).status,
        SubscriptionStatus.paused,
      );
    },
  );

  test('unknown price prefills an empty field and cannot save', () {
    final s = Subscription(
      id: 's',
      accountId: 'a',
      planName: '',
      cycle: BillingCycle.monthly,
      anchorDate: today,
      nextDueDate: today,
      localUpdatedAt: DateTime(2026),
    );
    final m = SubscriptionFormModel.fromSubscription(s, today: today);
    expect(m.priceText, isEmpty);
    expect(m.canSave, isFalse);
  });
}
