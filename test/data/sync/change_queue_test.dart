import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/sync/change_queue.dart';
import 'package:subtrack/domain/entities/subscription_draft.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

import '../local/local_test_env.dart';

void main() {
  late LocalTestEnv env;

  setUp(() => env = LocalTestEnv());
  tearDown(() => env.dispose());

  test('debounces rapid local writes into one flush callback', () async {
    var flushes = 0;
    final queue = ChangeQueue(
      db: env.db,
      debounce: const Duration(milliseconds: 50),
      onDirty: () => flushes++,
    )..start();
    addTearDown(queue.dispose);

    // Let initial baseline emissions settle.
    await pumpEventQueue();
    expect(flushes, 0);
    expect(await queue.hasPendingChanges(), isFalse);

    final acc = await env.accounts.create(platformId: 'chatgpt', label: 'a');
    await env.subscriptions.upsert(
      SubscriptionDraft(
        accountId: acc.id,
        planName: 'Plus',
        priceMinor: 2000,
        currency: 'USD',
        cycle: BillingCycle.monthly,
        anchorDate: LocalDate(2026, 12, 1),
        nextDueDate: LocalDate(2027, 1, 1),
      ),
    );

    expect(await queue.hasPendingChanges(), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 25));
    expect(flushes, 0);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(flushes, 1);
  });
}
