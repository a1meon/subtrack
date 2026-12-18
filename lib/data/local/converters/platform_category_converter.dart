import 'package:drift/drift.dart';

import '../../../domain/entities/platform_category.dart';

/// Stores [PlatformCategory] as its canonical V2 snake_case wire string
/// (`ai_tools`, `video`, `music`, `vpn`, `other`) and normalizes legacy values
/// (`ai` -> `aiTools`, `storage` -> `other`) when reading.
class PlatformCategoryConverter
    extends TypeConverter<PlatformCategory, String> {
  const PlatformCategoryConverter();

  @override
  PlatformCategory fromSql(String fromDb) => PlatformCategory.fromWire(fromDb);

  @override
  String toSql(PlatformCategory value) => value.wireValue;
}
