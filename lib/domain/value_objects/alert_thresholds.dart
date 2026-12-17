import 'package:freezed_annotation/freezed_annotation.dart';

part 'alert_thresholds.freezed.dart';
part 'alert_thresholds.g.dart';

/// User-adjustable alert thresholds; defaults confirmed in §16.1.
@freezed
abstract class AlertThresholds with _$AlertThresholds {
  const factory AlertThresholds({
    @Default(3) int dangerDays,
    @Default(7) int warningDays,
  }) = _AlertThresholds;

  factory AlertThresholds.fromJson(Map<String, Object?> json) =>
      _$AlertThresholdsFromJson(json);
}
