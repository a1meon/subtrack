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
