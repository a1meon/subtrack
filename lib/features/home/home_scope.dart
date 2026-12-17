import 'home_sections.dart';

/// Re-exported filter kind so callers need only this file.
typedef HomeFilterKind = HomeFilter;

/// What the home list shows. On phones only [HomeScope.filter] is used
/// (the segmented control); the Mac sidebar adds paused and per-platform.
sealed class HomeScope {
  const HomeScope();

  const factory HomeScope.filter(HomeFilter filter) = HomeScopeFilter;
  const factory HomeScope.paused() = HomeScopePaused;
  const factory HomeScope.platform(String platformId) = HomeScopePlatform;
}

final class HomeScopeFilter extends HomeScope {
  const HomeScopeFilter(this.filter);
  final HomeFilter filter;

  @override
  bool operator ==(Object other) =>
      other is HomeScopeFilter && other.filter == filter;

  @override
  int get hashCode => filter.hashCode;
}

final class HomeScopePaused extends HomeScope {
  const HomeScopePaused();

  @override
  bool operator ==(Object other) => other is HomeScopePaused;

  @override
  int get hashCode => 1;
}

final class HomeScopePlatform extends HomeScope {
  const HomeScopePlatform(this.platformId);
  final String platformId;

  @override
  bool operator ==(Object other) =>
      other is HomeScopePlatform && other.platformId == platformId;

  @override
  int get hashCode => platformId.hashCode;
}
