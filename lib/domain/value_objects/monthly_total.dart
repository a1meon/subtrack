import 'package:freezed_annotation/freezed_annotation.dart';

import 'money.dart';

part 'monthly_total.freezed.dart';

/// Monthly cost total for one currency; no FX conversion in phase one (§16.2).
@freezed
abstract class MonthlyTotal with _$MonthlyTotal {
  const factory MonthlyTotal({
    required Money total,
    required int subscriptionCount,
  }) = _MonthlyTotal;
}
