import 'package:json_annotation/json_annotation.dart';

/// Measurement unit for subscription quota / remaining balance
/// (docs/architecture.md §3.1, §4, `0002` SQL).
///
/// Canonical SQL values: `bytes`, `balance_minor`, `credits`.
enum QuotaUnit {
  @JsonValue('bytes')
  bytes('bytes'),
  @JsonValue('balance_minor')
  balanceMinor('balance_minor'),
  @JsonValue('credits')
  credits('credits');

  const QuotaUnit(this.wireValue);

  /// Canonical SQL / JSON wire value (`bytes` | `balance_minor` | `credits`).
  final String wireValue;

  /// Parses [raw] to a [QuotaUnit], or `null` when null/empty/unknown.
  static QuotaUnit? tryFromWire(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    return switch (normalized) {
      'bytes' => QuotaUnit.bytes,
      'balance_minor' || 'balanceminor' => QuotaUnit.balanceMinor,
      'credits' => QuotaUnit.credits,
      _ => null,
    };
  }

  /// Strictly parses [raw] to a [QuotaUnit], throwing [FormatException] on
  /// unrecognized values.
  static QuotaUnit fromWire(String raw) {
    final parsed = tryFromWire(raw);
    if (parsed == null) {
      throw FormatException('Unsupported quota_unit: $raw');
    }
    return parsed;
  }
}

/// Nullable JSON converter for [QuotaUnit].
class QuotaUnitJsonConverter implements JsonConverter<QuotaUnit?, Object?> {
  const QuotaUnitJsonConverter();

  @override
  QuotaUnit? fromJson(Object? json) =>
      json is String ? QuotaUnit.tryFromWire(json) : null;

  @override
  String? toJson(QuotaUnit? object) => object?.wireValue;
}
