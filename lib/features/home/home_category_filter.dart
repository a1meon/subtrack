import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/platform_category.dart';
import '../../domain/entities/subscription_view.dart';
import '../../shared/platform_categories.dart';

/// Each platform has one primary category. "全部" has no backing category.
enum UiCategoryFilter {
  all(null),
  ai(PlatformCategory.aiTools),
  video(PlatformCategory.video),
  music(PlatformCategory.music),
  vpn(PlatformCategory.vpn),
  design(PlatformCategory.design),
  development(PlatformCategory.development),
  cloudStorage(PlatformCategory.cloudStorage),
  productivity(PlatformCategory.productivity),
  membership(PlatformCategory.membership),
  security(PlatformCategory.security),
  other(PlatformCategory.other);

  const UiCategoryFilter(this.category);
  final PlatformCategory? category;
  String get label => category?.label ?? '全部';

  bool matchesPlatformCategory(PlatformCategory value) =>
      category == null || category == value;

  bool matchesView(SubscriptionView view) =>
      matchesPlatformCategory(view.category);
}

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
