import 'dart:async';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/platform.dart';
import '../../domain/entities/platform_category.dart';
import '../../domain/entities/read_channel.dart';
import '../../domain/services/clock.dart';
import '../repositories/platform_repository.dart';
import 'app_database.dart';
import 'custom_platform_style.dart';
import 'row_mappers.dart';

/// [PlatformRepository] backed by the bundled catalog plus the
/// `custom_platforms` table.
class DriftPlatformRepository implements PlatformRepository {
  DriftPlatformRepository({
    required this._db,
    required this._loadBuiltIns,
    required this._clock,
    this._uuid = const Uuid(),
  });

  final AppDatabase _db;
  final Future<List<Platform>> Function() _loadBuiltIns;
  final Clock _clock;
  final Uuid _uuid;
  Future<List<Platform>>? _builtIns;

  Future<List<Platform>> _catalog() => _builtIns ??= _loadBuiltIns();

  /// Built-ins first (catalog order), then custom platforms by name.
  @override
  Stream<List<Platform>> watchAll() async* {
    final builtIns = await _catalog();
    final query = _db.select(_db.customPlatforms)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    yield* query.watch().map(
      (rows) =>
          List.unmodifiable([...builtIns, for (final r in rows) r.toEntity()]),
    );
  }

  @override
  Future<Platform> addCustom({
    required String name,
    String? homepageUrl,
    PlatformCategory category = PlatformCategory.other,
    ReadChannel? readChannel,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    final id = _uuid.v4();
    await _db
        .into(_db.customPlatforms)
        .insert(
          CustomPlatformsCompanion.insert(
            id: id,
            name: trimmed,
            monogram: Value(customPlatformMonogram(trimmed)),
            homepageUrl: Value(homepageUrl),
            category: Value(category),
            readChannel: Value(readChannel),
            localUpdatedAt: _clock.now().toUtc(),
          ),
        );
    final row = await (_db.select(
      _db.customPlatforms,
    )..where((t) => t.id.equals(id))).getSingle();
    return row.toEntity();
  }
}
