import 'package:freezed_annotation/freezed_annotation.dart';

part 'field_conflict.freezed.dart';

/// A field the user edited manually that differs from the read value (§6).
/// The UI lets the user choose "use read value" or "keep mine".
@freezed
abstract class FieldConflict with _$FieldConflict {
  const factory FieldConflict({
    required String subscriptionId,

    /// Field name as used in `Subscription.manualFields`, e.g. `planName`.
    required String field,
    required Object? currentValue,
    required Object? readValue,
  }) = _FieldConflict;
}
