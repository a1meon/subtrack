import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/services/draft_validation.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';

import '../../support/factories.dart';

SubscriptionDraft draft({
  String accountId = 'acc-1',
  int priceMinor = 2000,
  String currency = 'USD',
  BillingCycle cycle = BillingCycle.monthly,
  List<int>? reminderOffsets,
  String? note,
}) => SubscriptionDraft(
  accountId: accountId,
  priceMinor: priceMinor,
  currency: currency,
  cycle: cycle,
  anchorDate: d('2027-01-01'),
  reminderOffsets: reminderOffsets,
  note: note,
);

void main() {
  test('a normal draft is valid', () {
    expect(validateDraft(draft()), isEmpty);
    expect(
      validateDraft(draft(priceMinor: 0, reminderOffsets: [3, 1, 0])),
      isEmpty,
    );
    expect(
      validateDraft(
        draft(cycle: const BillingCycle(unit: CycleUnit.day, count: 120)),
      ),
      isEmpty,
    );
  });

  test('reports each problem', () {
    expect(validateDraft(draft(accountId: ' ')), ['请选择账号']);
    expect(validateDraft(draft(priceMinor: -1)), ['价格不能为负数']);
    for (final c in ['usd', 'US', 'USDT', '']) {
      expect(validateDraft(draft(currency: c)), hasLength(1), reason: c);
    }
    expect(
      validateDraft(
        draft(cycle: const BillingCycle(unit: CycleUnit.month, count: 0)),
      ),
      hasLength(1),
    );
    expect(
      validateDraft(
        draft(cycle: const BillingCycle(unit: CycleUnit.month, count: 121)),
      ),
      hasLength(1),
    );
    expect(validateDraft(draft(reminderOffsets: [-1])), hasLength(1));
    expect(validateDraft(draft(reminderOffsets: [366])), hasLength(1));
    expect(validateDraft(draft(reminderOffsets: [1, 1])), ['提醒天数不能重复']);
    expect(validateDraft(draft(note: 'x' * 1001)), hasLength(1));
    expect(validateDraft(draft(note: '字' * 1000)), isEmpty);
  });

  test('several problems at once', () {
    expect(
      validateDraft(draft(accountId: '', priceMinor: -5, currency: 'x')),
      hasLength(3),
    );
  });
}
