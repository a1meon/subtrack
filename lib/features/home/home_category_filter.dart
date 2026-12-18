import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/platform_category.dart';
import '../../domain/entities/subscription_view.dart';

/// View-layer 5-tab category filter for Home and PlatformPicker.
///
/// Isolates W4 Step 1 from `lib/domain/entities/platform_category.dart` while
/// W2 adds `PlatformCategory.vpn` in parallel. Step 2 will bind [vpn] directly
/// to `PlatformCategory.vpn` after rebasing W2.
enum UiCategoryFilter {
  all('全部'),
  ai('AI 工具'),
  video('视频'),
  music('音乐'),
  vpn('VPN 节点');

  const UiCategoryFilter(this.label);

  final String label;

  /// Matches a domain [PlatformCategory].
  bool matchesPlatformCategory(PlatformCategory category) => switch (this) {
    UiCategoryFilter.all => true,
    UiCategoryFilter.ai => category == PlatformCategory.ai,
    UiCategoryFilter.video => category == PlatformCategory.video,
    UiCategoryFilter.music => category == PlatformCategory.music,
    // Bound to empty set until W2 lands `PlatformCategory.vpn`.
    UiCategoryFilter.vpn => false,
  };

  /// Matches a home [SubscriptionView].
  bool matchesView(SubscriptionView view) =>
      matchesPlatformCategory(view.platform.category);
}

/// Human-readable Chinese label for a domain [PlatformCategory].
String uiCategoryLabelOf(PlatformCategory category) => switch (category) {
  PlatformCategory.ai => 'AI 工具',
  PlatformCategory.video => '视频',
  PlatformCategory.music => '音乐',
  PlatformCategory.storage => '云存储',
  PlatformCategory.other => '其他',
};

/// Active category tab selected on the Home screen (synchronized between
/// the horizontal `SlidingCategoryBar` and the macOS `HomeSidebar`).
class HomeCategoryNotifier extends Notifier<UiCategoryFilter> {
  @override
  UiCategoryFilter build() => UiCategoryFilter.all;

  void set(UiCategoryFilter filter) => state = filter;
}

final homeCategoryProvider =
    NotifierProvider<HomeCategoryNotifier, UiCategoryFilter>(
      HomeCategoryNotifier.new,
    );

/// Subscription ID currently expanded inline in mobile accordion mode
/// (at most one row expanded at a time).
class ExpandedSubscriptionNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void toggle(String id) => state = state == id ? null : id;

  void expand(String? id) => state = id;
}

final expandedSubscriptionProvider =
    NotifierProvider<ExpandedSubscriptionNotifier, String?>(
      ExpandedSubscriptionNotifier.new,
    );
