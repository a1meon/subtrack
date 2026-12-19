import 'package:drift/drift.dart';

import '../../../domain/entities/platform_category.dart';

/// Stores the full local category, independent of the V2 cloud constraint.
class PlatformCategoryConverter
    extends TypeConverter<PlatformCategory, String> {
  const PlatformCategoryConverter();

  @override
  PlatformCategory fromSql(String fromDb) => PlatformCategory.fromWire(fromDb);

  @override
  String toSql(PlatformCategory value) => value.wireValue;
}
