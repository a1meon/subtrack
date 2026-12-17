import 'package:freezed_annotation/freezed_annotation.dart';

part 'money.freezed.dart';
part 'money.g.dart';

/// An amount in the currency's minor unit (cents/fen) to avoid floating
/// point (docs/architecture.md §12).
@freezed
abstract class Money with _$Money {
  const factory Money({
    required int priceMinor,

    /// ISO 4217 code, e.g. `CNY`, `USD`.
    required String currency,
  }) = _Money;

  factory Money.fromJson(Map<String, Object?> json) => _$MoneyFromJson(json);
}
