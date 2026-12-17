import '../../../domain/entities/platform.dart';
import '../platform_repository.dart';
import 'in_memory_store.dart';

/// Fake [PlatformRepository] for front-end development.
class InMemoryPlatformRepository implements PlatformRepository {
  InMemoryPlatformRepository(this._store);

  final InMemoryStore _store;

  @override
  Stream<List<Platform>> watchAll() =>
      _store.watch(() => List.unmodifiable(_store.platforms));

  @override
  Future<Platform> addCustom({
    required String name,
    String? homepageUrl,
  }) async {
    final trimmed = name.trim();
    final platform = Platform(
      id: _store.uuid.v4(),
      name: trimmed,
      monogram: trimmed.isEmpty
          ? '?'
          : String.fromCharCode(trimmed.runes.first).toUpperCase(),
      // TODO(F3): hash the name into the chart palette (docs/design/03).
      colorLight: '#4F46E5',
      colorDark: '#8B8CF8',
      homepageUrl: homepageUrl,
      isCustom: true,
    );
    _store.platforms.add(platform);
    _store.notify();
    return platform;
  }
}
