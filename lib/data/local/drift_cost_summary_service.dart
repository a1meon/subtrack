import '../../domain/services/cost_summary.dart';
import '../../domain/value_objects/monthly_total.dart';
import '../repositories/cost_summary_service.dart';
import 'drift_subscription_repository.dart';

/// [CostSummaryService] over the local subscriptions (§3.2, §16.2).
class DriftCostSummaryService implements CostSummaryService {
  DriftCostSummaryService(this._subscriptions);

  final DriftSubscriptionRepository _subscriptions;

  @override
  Stream<List<MonthlyTotal>> watchMonthlyTotals() =>
      _subscriptions.watchActive().map(summarizeMonthly);
}
