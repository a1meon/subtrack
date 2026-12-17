// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'billing_cycle.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BillingCycle _$BillingCycleFromJson(Map<String, dynamic> json) =>
    _BillingCycle(
      unit: $enumDecode(_$CycleUnitEnumMap, json['unit']),
      count: (json['count'] as num?)?.toInt() ?? 1,
    );

Map<String, dynamic> _$BillingCycleToJson(_BillingCycle instance) =>
    <String, dynamic>{
      'unit': _$CycleUnitEnumMap[instance.unit]!,
      'count': instance.count,
    };

const _$CycleUnitEnumMap = {
  CycleUnit.day: 'day',
  CycleUnit.week: 'week',
  CycleUnit.month: 'month',
  CycleUnit.year: 'year',
};
