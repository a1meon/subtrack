import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/billing_cycle.dart';
import '../value_objects/cycle_unit.dart';

part 'plan_preset.freezed.dart';
part 'plan_preset.g.dart';

/// Preset plan entry attached to a built-in / OTA catalog platform
/// (docs/architecture.md §3.1, §3.3). Never synced to `custom_platforms`.
@freezed
abstract class PlanPreset with _$PlanPreset {
  @Assert(
    '(priceMinor == null) == (currency == null)',
    'priceMinor and currency must both be set or both be null',
  )
  @Assert('priceMinor == null || priceMinor >= 0', 'priceMinor must be >= 0')
  @Assert('cycleCount >= 1', 'cycleCount must be >= 1')
  const factory PlanPreset({
    required String planName,
    int? priceMinor,
    String? currency,
    @Default(CycleUnit.month) CycleUnit cycleUnit,
    @Default(1) int cycleCount,
  }) = _PlanPreset;

  const PlanPreset._();

  factory PlanPreset.fromJson(Map<String, Object?> json) =>
      _$PlanPresetFromJson(json);

  BillingCycle get cycle => BillingCycle(unit: cycleUnit, count: cycleCount);
}
