import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/drift_subscription_repository.dart';
import 'package:subtrack/data/local/today_stream.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

import 'local_test_env.dart';

void main() {
  test(
    'first completes immediately (cancel does not wait for midnight)',
    () async {
      final today = await watchToday(FixedClock(DateTime(2026, 12, 17, 10)))
          .first
          .timeout(const Duration(seconds: 1));
      expect(today, LocalDate(2026, 12, 17));
    },
  );

  test('emits again after local midnight', () async {
    final clock = TestClock(DateTime(2026, 12, 31, 23, 59, 59, 900));
    final seen = <LocalDate>[];
    final sub = watchToday(clock).listen(seen.add);
    await pumpEventQueue();
    clock.current = DateTime(2027, 1, 1, 0, 0, 1);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    await sub.cancel();
    expect(seen, [LocalDate(2026, 12, 31), LocalDate(2027, 1, 1)]);
  });

  test('watchHome().first works with the default today stream', () async {
    final env = LocalTestEnv();
    addTearDown(env.dispose);
    final repo = DriftSubscriptionRepository(
      db: env.db,
      platforms: env.platforms,
      clock: env.clock,
    );
    expect(
      await repo.watchHome().first.timeout(const Duration(seconds: 2)),
      isEmpty,
    );
  });
}
