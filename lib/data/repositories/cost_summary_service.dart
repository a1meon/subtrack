import '../../domain/value_objects/monthly_total.dart';

/// docs/architecture.md §13.
abstract interface class CostSummaryService {
  Stream<List<MonthlyTotal>> watchMonthlyTotals(); // 按币种
}
