// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan_preset.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PlanPreset _$PlanPresetFromJson(Map<String, dynamic> json) => _PlanPreset(
  planName: json['planName'] as String,
  priceMinor: (json['priceMinor'] as num?)?.toInt(),
  currency: json['currency'] as String?,
  cycleUnit:
      $enumDecodeNullable(_$CycleUnitEnumMap, json['cycleUnit']) ??
      CycleUnit.month,
  cycleCount: (json['cycleCount'] as num?)?.toInt() ?? 1,
);

Map<String, dynamic> _$PlanPresetToJson(_PlanPreset instance) =>
    <String, dynamic>{
      'planName': instance.planName,
      'priceMinor': instance.priceMinor,
      'currency': instance.currency,
      'cycleUnit': _$CycleUnitEnumMap[instance.cycleUnit]!,
      'cycleCount': instance.cycleCount,
    };

const _$CycleUnitEnumMap = {
  CycleUnit.day: 'day',
  CycleUnit.week: 'week',
  CycleUnit.month: 'month',
  CycleUnit.year: 'year',
};
