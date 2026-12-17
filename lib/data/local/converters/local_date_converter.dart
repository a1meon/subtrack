import 'package:drift/drift.dart';

import '../../../domain/value_objects/local_date.dart';

/// Stores [LocalDate] as ISO `yyyy-MM-dd` text, so SQL ordering by the
/// column equals date ordering and no time zone is involved (§3.2).
class LocalDateConverter extends TypeConverter<LocalDate, String> {
  const LocalDateConverter();

  @override
  LocalDate fromSql(String fromDb) => LocalDate.parse(fromDb);

  @override
  String toSql(LocalDate value) => value.toString();
}
