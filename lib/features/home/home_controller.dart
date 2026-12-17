import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/di.dart';
import '../../domain/entities/subscription_view.dart';
import '../../domain/value_objects/monthly_total.dart';

part 'home_controller.g.dart';

/// Home list, sorted by next due date (§13 `watchHome`).
@riverpod
Stream<List<SubscriptionView>> homeSubscriptions(Ref ref) =>
    ref.watch(subscriptionRepositoryProvider).watchHome();

/// Monthly totals per currency.
@riverpod
Stream<List<MonthlyTotal>> homeMonthlyTotals(Ref ref) =>
    ref.watch(costSummaryServiceProvider).watchMonthlyTotals();
