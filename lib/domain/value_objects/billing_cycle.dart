import 'package:freezed_annotation/freezed_annotation.dart';

import 'cycle_unit.dart';

part 'billing_cycle.freezed.dart';
part 'billing_cycle.g.dart';

/// Billing period: [count] × [unit]. Quarterly = month × 3; custom = every
/// N days/months (docs/architecture.md §3.1). [count] is 1–120.
@freezed
abstract class BillingCycle with _$BillingCycle {
  const factory BillingCycle({required CycleUnit unit, @Default(1) int count}) =
      _BillingCycle;

  const BillingCycle._();

  static const monthly = BillingCycle(unit: CycleUnit.month);
  static const yearly = BillingCycle(unit: CycleUnit.year);
  static const quarterly = BillingCycle(unit: CycleUnit.month, count: 3);

  factory BillingCycle.fromJson(Map<String, Object?> json) =>
      _$BillingCycleFromJson(json);
}
