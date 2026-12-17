// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Home list, sorted by next due date (§13 `watchHome`).

@ProviderFor(homeSubscriptions)
final homeSubscriptionsProvider = HomeSubscriptionsProvider._();

/// Home list, sorted by next due date (§13 `watchHome`).

final class HomeSubscriptionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SubscriptionView>>,
          List<SubscriptionView>,
          Stream<List<SubscriptionView>>
        >
    with
        $FutureModifier<List<SubscriptionView>>,
        $StreamProvider<List<SubscriptionView>> {
  /// Home list, sorted by next due date (§13 `watchHome`).
  HomeSubscriptionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeSubscriptionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeSubscriptionsHash();

  @$internal
  @override
  $StreamProviderElement<List<SubscriptionView>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<SubscriptionView>> create(Ref ref) {
    return homeSubscriptions(ref);
  }
}

String _$homeSubscriptionsHash() => r'c645e08c7764d6bba701ef6619e9682dc38b80b7';

/// Monthly totals per currency.

@ProviderFor(homeMonthlyTotals)
final homeMonthlyTotalsProvider = HomeMonthlyTotalsProvider._();

/// Monthly totals per currency.

final class HomeMonthlyTotalsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MonthlyTotal>>,
          List<MonthlyTotal>,
          Stream<List<MonthlyTotal>>
        >
    with
        $FutureModifier<List<MonthlyTotal>>,
        $StreamProvider<List<MonthlyTotal>> {
  /// Monthly totals per currency.
  HomeMonthlyTotalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeMonthlyTotalsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeMonthlyTotalsHash();

  @$internal
  @override
  $StreamProviderElement<List<MonthlyTotal>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<MonthlyTotal>> create(Ref ref) {
    return homeMonthlyTotals(ref);
  }
}

String _$homeMonthlyTotalsHash() => r'24ee2a3b2ff939bb52a81523737990251802ff23';

/// Cloud sync state for the status line under the title.

@ProviderFor(syncState)
final syncStateProvider = SyncStateProvider._();

/// Cloud sync state for the status line under the title.

final class SyncStateProvider
    extends
        $FunctionalProvider<AsyncValue<SyncState>, SyncState, Stream<SyncState>>
    with $FutureModifier<SyncState>, $StreamProvider<SyncState> {
  /// Cloud sync state for the status line under the title.
  SyncStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncStateHash();

  @$internal
  @override
  $StreamProviderElement<SyncState> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<SyncState> create(Ref ref) {
    return syncState(ref);
  }
}

String _$syncStateHash() => r'3beab8c29f6b451c81e0b4ebb82efb329fb57a03';

/// What the list shows: a filter segment, paused only, or one platform.

@ProviderFor(HomeScopeState)
final homeScopeStateProvider = HomeScopeStateProvider._();

/// What the list shows: a filter segment, paused only, or one platform.
final class HomeScopeStateProvider
    extends $NotifierProvider<HomeScopeState, HomeScope> {
  /// What the list shows: a filter segment, paused only, or one platform.
  HomeScopeStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeScopeStateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeScopeStateHash();

  @$internal
  @override
  HomeScopeState create() => HomeScopeState();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeScope value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeScope>(value),
    );
  }
}

String _$homeScopeStateHash() => r'668541f3d76ea2cab0d944d66f1db1ba6de9880f';

/// What the list shows: a filter segment, paused only, or one platform.

abstract class _$HomeScopeState extends $Notifier<HomeScope> {
  HomeScope build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HomeScope, HomeScope>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HomeScope, HomeScope>,
              HomeScope,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Summary card shows monthly (false) or yearly (true) amounts.

@ProviderFor(ShowYearly)
final showYearlyProvider = ShowYearlyProvider._();

/// Summary card shows monthly (false) or yearly (true) amounts.
final class ShowYearlyProvider extends $NotifierProvider<ShowYearly, bool> {
  /// Summary card shows monthly (false) or yearly (true) amounts.
  ShowYearlyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'showYearlyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$showYearlyHash();

  @$internal
  @override
  ShowYearly create() => ShowYearly();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$showYearlyHash() => r'46b2500c2c812cc7b1bba32bc04e55543baa8f1b';

/// Summary card shows monthly (false) or yearly (true) amounts.

abstract class _$ShowYearly extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Search text (Mac sidebar, ⌘F).

@ProviderFor(HomeSearch)
final homeSearchProvider = HomeSearchProvider._();

/// Search text (Mac sidebar, ⌘F).
final class HomeSearchProvider extends $NotifierProvider<HomeSearch, String> {
  /// Search text (Mac sidebar, ⌘F).
  HomeSearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeSearchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeSearchHash();

  @$internal
  @override
  HomeSearch create() => HomeSearch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$homeSearchHash() => r'68c7aa5ea3fb0c8c507d9109f6fb3fd8f029567e';

/// Search text (Mac sidebar, ⌘F).

abstract class _$HomeSearch extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the "已暂停" group is expanded (collapsed by default).

@ProviderFor(PausedExpanded)
final pausedExpandedProvider = PausedExpandedProvider._();

/// Whether the "已暂停" group is expanded (collapsed by default).
final class PausedExpandedProvider
    extends $NotifierProvider<PausedExpanded, bool> {
  /// Whether the "已暂停" group is expanded (collapsed by default).
  PausedExpandedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pausedExpandedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pausedExpandedHash();

  @$internal
  @override
  PausedExpanded create() => PausedExpanded();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$pausedExpandedHash() => r'26addabfd22c58863cdc5929813b13419f6f3a2e';

/// Whether the "已暂停" group is expanded (collapsed by default).

abstract class _$PausedExpanded extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Selected subscription in the multi-pane layout.

@ProviderFor(SelectedSubscription)
final selectedSubscriptionProvider = SelectedSubscriptionProvider._();

/// Selected subscription in the multi-pane layout.
final class SelectedSubscriptionProvider
    extends $NotifierProvider<SelectedSubscription, String?> {
  /// Selected subscription in the multi-pane layout.
  SelectedSubscriptionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedSubscriptionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedSubscriptionHash();

  @$internal
  @override
  SelectedSubscription create() => SelectedSubscription();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$selectedSubscriptionHash() =>
    r'6e6776e3b4b75521a121ffbc8d3a6c9e678615f0';

/// Selected subscription in the multi-pane layout.

abstract class _$SelectedSubscription extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
