import '../../../domain/entities/platform.dart';
import '../../../domain/entities/platform_category.dart';
import '../../../domain/entities/read_channel.dart';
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
    String? iconEmoji,
    PlatformCategory category = PlatformCategory.other,
    ReadChannel? readChannel,
  }) async {
    final trimmed = name.trim();
    final platform = Platform(
      id: _store.uuid.v4(),
      name: trimmed,
      monogram: trimmed.isEmpty
          ? '?'
          : String.fromCharCode(trimmed.runes.first).toUpperCase(),
      colorLight: '#4F46E5',
      colorDark: '#8B8CF8',
      iconEmoji: iconEmoji?.trim().isEmpty ?? true ? null : iconEmoji!.trim(),
      homepageUrl: homepageUrl,
      category: category,
      readChannel: readChannel,
      supportsWebReader: readsFromPanel(readChannel, homepageUrl),
      isCustom: true,
    );
    _store.platforms.add(platform);
    _store.notify();
    return platform;
  }

  @override
  Future<Platform> updateCustom({
    required String id,
    String? name,
    String? iconEmoji,
    PlatformCategory? category,
  }) async {
    final idx = _store.platforms.indexWhere((p) => p.id == id);
    if (idx < 0) {
      throw StateError('Custom platform $id not found');
    }
    final current = _store.platforms[idx];
    final nextName = name?.trim();
    final nextIconEmoji = iconEmoji == null
        ? current.iconEmoji
        : (iconEmoji.trim().isEmpty ? null : iconEmoji.trim());
    final updated = current.copyWith(
      name: (nextName != null && nextName.isNotEmpty) ? nextName : current.name,
      monogram: (nextName != null && nextName.isNotEmpty)
          ? String.fromCharCode(nextName.runes.first).toUpperCase()
          : current.monogram,
      iconEmoji: nextIconEmoji,
      category: category ?? current.category,
    );
    _store.platforms[idx] = updated;
    _store.notify();
    return updated;
  }
}
