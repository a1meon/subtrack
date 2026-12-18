import '../../domain/entities/platform.dart';
import '../../domain/entities/platform_category.dart';
import '../../domain/entities/read_channel.dart';

/// docs/architecture.md §13.
abstract interface class PlatformRepository {
  Stream<List<Platform>> watchAll(); // 内置目录 + 自建
  Future<Platform> addCustom({
    required String name,
    String? homepageUrl,
    PlatformCategory category = PlatformCategory.other,
    ReadChannel? readChannel,
  });
}
