import 'dart:convert';

import 'package:drift/drift.dart';

/// Stores a `List<int>` as a JSON array (e.g. `reminder_offsets`).
class IntListConverter extends TypeConverter<List<int>, String> {
  const IntListConverter();

  @override
  List<int> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List<Object?>).cast<int>();

  @override
  String toSql(List<int> value) => jsonEncode(value);
}
