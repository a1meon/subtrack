import 'package:drift/drift.dart';

import '../../../domain/entities/quota_unit.dart';

/// Stores [QuotaUnit] as its canonical V2 snake_case wire string
/// (`bytes`, `balance_minor`, `credits`).
class QuotaUnitConverter extends TypeConverter<QuotaUnit, String> {
  const QuotaUnitConverter();

  @override
  QuotaUnit fromSql(String fromDb) => QuotaUnit.fromWire(fromDb);

  @override
  String toSql(QuotaUnit value) => value.wireValue;
}
