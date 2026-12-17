import '../../../domain/services/cost_summary.dart';
import '../../../domain/value_objects/monthly_total.dart';
import '../cost_summary_service.dart';
import 'in_memory_store.dart';

/// Fake [CostSummaryService]: per-currency totals, no FX conversion.
class InMemoryCostSummaryService implements CostSummaryService {
  InMemoryCostSummaryService(this._store);

  final InMemoryStore _store;

  @override
  Stream<List<MonthlyTotal>> watchMonthlyTotals() =>
      _store.watch(() => summarizeMonthly(_store.subscriptions));
}
