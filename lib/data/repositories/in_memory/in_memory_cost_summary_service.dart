import '../../../domain/entities/subscription_status.dart';
import '../../../domain/value_objects/money.dart';
import '../../../domain/value_objects/monthly_total.dart';
import '../cost_summary_service.dart';
import 'fake_rules.dart';
import 'in_memory_store.dart';

/// Fake [CostSummaryService]: per-currency totals, no FX conversion.
class InMemoryCostSummaryService implements CostSummaryService {
  InMemoryCostSummaryService(this._store);

  final InMemoryStore _store;

  @override
  Stream<List<MonthlyTotal>> watchMonthlyTotals() => _store.watch(() {
    final sums = <String, (int, int)>{};
    for (final s in _store.subscriptions) {
      if (s.deletedAt != null || s.status == SubscriptionStatus.paused) {
        continue;
      }
      final (amount, count) = sums[s.currency] ?? (0, 0);
      sums[s.currency] = (amount + fakeMonthlyCostMinor(s), count + 1);
    }
    return [
      for (final MapEntry(key: currency, value: (amount, count))
          in sums.entries)
        MonthlyTotal(
          total: Money(priceMinor: amount, currency: currency),
          subscriptionCount: count,
        ),
    ];
  });
}
