import '../../domain/entities/platform.dart';

/// docs/architecture.md §13.
abstract interface class PlatformRepository {
  Stream<List<Platform>> watchAll(); // 内置目录 + 自建
  Future<Platform> addCustom({required String name, String? homepageUrl});
}
