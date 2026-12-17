import 'dart:convert';

import 'package:drift/drift.dart';

/// Stores a `Set<String>` as a sorted JSON array (e.g. `manual_fields`).
class StringSetConverter extends TypeConverter<Set<String>, String> {
  const StringSetConverter();

  @override
  Set<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List<Object?>).cast<String>().toSet();

  @override
  String toSql(Set<String> value) => jsonEncode(value.toList()..sort());
}
