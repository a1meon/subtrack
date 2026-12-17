// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'alert_thresholds.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AlertThresholds _$AlertThresholdsFromJson(Map<String, dynamic> json) =>
    _AlertThresholds(
      dangerDays: (json['dangerDays'] as num?)?.toInt() ?? 3,
      warningDays: (json['warningDays'] as num?)?.toInt() ?? 7,
    );

Map<String, dynamic> _$AlertThresholdsToJson(_AlertThresholds instance) =>
    <String, dynamic>{
      'dangerDays': instance.dangerDays,
      'warningDays': instance.warningDays,
    };
