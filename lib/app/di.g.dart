// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'di.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(clock)
final clockProvider = ClockProvider._();

final class ClockProvider extends $FunctionalProvider<Clock, Clock, Clock>
    with $Provider<Clock> {
  ClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clockHash();

  @$internal
  @override
  $ProviderElement<Clock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Clock create(Ref ref) {
    return clock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Clock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Clock>(value),
    );
  }
}

String _$clockHash() => r'65bbf5b11d4d104a35ce0439525ea827058534d8';

/// `--dart-define=SUBTRACK_FAKE_DATA=true` (see [AppEnv.useFakeData]);
/// widget tests override it with `true`.

@ProviderFor(useFakeData)
final useFakeDataProvider = UseFakeDataProvider._();

/// `--dart-define=SUBTRACK_FAKE_DATA=true` (see [AppEnv.useFakeData]);
/// widget tests override it with `true`.

final class UseFakeDataProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// `--dart-define=SUBTRACK_FAKE_DATA=true` (see [AppEnv.useFakeData]);
  /// widget tests override it with `true`.
  UseFakeDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'useFakeDataProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$useFakeDataHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return useFakeData(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$useFakeDataHash() => r'a908f9d7557bd62b646ba781391ec14f2b426f8f';

/// Shared state of the in-memory fakes (fake-data mode only).

@ProviderFor(inMemoryStore)
final inMemoryStoreProvider = InMemoryStoreProvider._();

/// Shared state of the in-memory fakes (fake-data mode only).

final class InMemoryStoreProvider
    extends $FunctionalProvider<InMemoryStore, InMemoryStore, InMemoryStore>
    with $Provider<InMemoryStore> {
  /// Shared state of the in-memory fakes (fake-data mode only).
  InMemoryStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inMemoryStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inMemoryStoreHash();

  @$internal
  @override
  $ProviderElement<InMemoryStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  InMemoryStore create(Ref ref) {
    return inMemoryStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InMemoryStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InMemoryStore>(value),
    );
  }
}

String _$inMemoryStoreHash() => r'96da335bab8a7038e02cecb4d1624b6e088f0930';

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'365ef3f215d780c29a21b6328f0b547a8363c6a6';

@ProviderFor(platformRepository)
final platformRepositoryProvider = PlatformRepositoryProvider._();

final class PlatformRepositoryProvider
    extends
        $FunctionalProvider<
          PlatformRepository,
          PlatformRepository,
          PlatformRepository
        >
    with $Provider<PlatformRepository> {
  PlatformRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'platformRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$platformRepositoryHash();

  @$internal
  @override
  $ProviderElement<PlatformRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlatformRepository create(Ref ref) {
    return platformRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlatformRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlatformRepository>(value),
    );
  }
}

String _$platformRepositoryHash() =>
    r'b91fd34360441b486a9d6df0dc0352d3b2b66a7a';

@ProviderFor(driftAccountRepository)
final driftAccountRepositoryProvider = DriftAccountRepositoryProvider._();

final class DriftAccountRepositoryProvider
    extends
        $FunctionalProvider<
          DriftAccountRepository,
          DriftAccountRepository,
          DriftAccountRepository
        >
    with $Provider<DriftAccountRepository> {
  DriftAccountRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'driftAccountRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$driftAccountRepositoryHash();

  @$internal
  @override
  $ProviderElement<DriftAccountRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DriftAccountRepository create(Ref ref) {
    return driftAccountRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DriftAccountRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DriftAccountRepository>(value),
    );
  }
}

String _$driftAccountRepositoryHash() =>
    r'8dd94b563fd6b6442cc07a7cbb916f7c4c9baab1';

@ProviderFor(accountRepository)
final accountRepositoryProvider = AccountRepositoryProvider._();

final class AccountRepositoryProvider
    extends
        $FunctionalProvider<
          AccountRepository,
          AccountRepository,
          AccountRepository
        >
    with $Provider<AccountRepository> {
  AccountRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountRepositoryHash();

  @$internal
  @override
  $ProviderElement<AccountRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AccountRepository create(Ref ref) {
    return accountRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountRepository>(value),
    );
  }
}

String _$accountRepositoryHash() => r'96ae3c4f5b4c81150a9285c8f162eab8911980c0';

@ProviderFor(driftSubscriptionRepository)
final driftSubscriptionRepositoryProvider =
    DriftSubscriptionRepositoryProvider._();

final class DriftSubscriptionRepositoryProvider
    extends
        $FunctionalProvider<
          DriftSubscriptionRepository,
          DriftSubscriptionRepository,
          DriftSubscriptionRepository
        >
    with $Provider<DriftSubscriptionRepository> {
  DriftSubscriptionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'driftSubscriptionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$driftSubscriptionRepositoryHash();

  @$internal
  @override
  $ProviderElement<DriftSubscriptionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DriftSubscriptionRepository create(Ref ref) {
    return driftSubscriptionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DriftSubscriptionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DriftSubscriptionRepository>(value),
    );
  }
}

String _$driftSubscriptionRepositoryHash() =>
    r'd800e378479529279f0c9d9f51d43dd4d013ef8a';

@ProviderFor(subscriptionRepository)
final subscriptionRepositoryProvider = SubscriptionRepositoryProvider._();

final class SubscriptionRepositoryProvider
    extends
        $FunctionalProvider<
          SubscriptionRepository,
          SubscriptionRepository,
          SubscriptionRepository
        >
    with $Provider<SubscriptionRepository> {
  SubscriptionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionRepositoryHash();

  @$internal
  @override
  $ProviderElement<SubscriptionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SubscriptionRepository create(Ref ref) {
    return subscriptionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscriptionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscriptionRepository>(value),
    );
  }
}

String _$subscriptionRepositoryHash() =>
    r'e215085f33d7660aa111e93e0ed129cd84a27abd';

@ProviderFor(costSummaryService)
final costSummaryServiceProvider = CostSummaryServiceProvider._();

final class CostSummaryServiceProvider
    extends
        $FunctionalProvider<
          CostSummaryService,
          CostSummaryService,
          CostSummaryService
        >
    with $Provider<CostSummaryService> {
  CostSummaryServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'costSummaryServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$costSummaryServiceHash();

  @$internal
  @override
  $ProviderElement<CostSummaryService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CostSummaryService create(Ref ref) {
    return costSummaryService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CostSummaryService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CostSummaryService>(value),
    );
  }
}

String _$costSummaryServiceHash() =>
    r'14ca49e86e27d03f802e367470e15d8736a39ef7';

@ProviderFor(syncEngine)
final syncEngineProvider = SyncEngineProvider._();

final class SyncEngineProvider
    extends $FunctionalProvider<SyncEngine?, SyncEngine?, SyncEngine?>
    with $Provider<SyncEngine?> {
  SyncEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncEngineHash();

  @$internal
  @override
  $ProviderElement<SyncEngine?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncEngine? create(Ref ref) {
    return syncEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncEngine? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncEngine?>(value),
    );
  }
}

String _$syncEngineHash() => r'a2e8466cb4e4231986b27886a179dd2373bcb502';

@ProviderFor(syncService)
final syncServiceProvider = SyncServiceProvider._();

final class SyncServiceProvider
    extends $FunctionalProvider<SyncService, SyncService, SyncService>
    with $Provider<SyncService> {
  SyncServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncServiceHash();

  @$internal
  @override
  $ProviderElement<SyncService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncService create(Ref ref) {
    return syncService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncService>(value),
    );
  }
}

String _$syncServiceHash() => r'c1550249936bdde3875e228de54a267ace8f88c1';

@ProviderFor(ruleVerifier)
final ruleVerifierProvider = RuleVerifierProvider._();

final class RuleVerifierProvider
    extends $FunctionalProvider<RuleVerifier, RuleVerifier, RuleVerifier>
    with $Provider<RuleVerifier> {
  RuleVerifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ruleVerifierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ruleVerifierHash();

  @$internal
  @override
  $ProviderElement<RuleVerifier> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RuleVerifier create(Ref ref) {
    return ruleVerifier(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RuleVerifier value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RuleVerifier>(value),
    );
  }
}

String _$ruleVerifierHash() => r'257a02ca60ba108f8a4450b8d1320e5acb0ff619';

@ProviderFor(multiSourceReleaseClient)
final multiSourceReleaseClientProvider = MultiSourceReleaseClientProvider._();

final class MultiSourceReleaseClientProvider
    extends
        $FunctionalProvider<
          MultiSourceReleaseClient,
          MultiSourceReleaseClient,
          MultiSourceReleaseClient
        >
    with $Provider<MultiSourceReleaseClient> {
  MultiSourceReleaseClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'multiSourceReleaseClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$multiSourceReleaseClientHash();

  @$internal
  @override
  $ProviderElement<MultiSourceReleaseClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MultiSourceReleaseClient create(Ref ref) {
    return multiSourceReleaseClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MultiSourceReleaseClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MultiSourceReleaseClient>(value),
    );
  }
}

String _$multiSourceReleaseClientHash() =>
    r'69c7e1f47999d1eceddb2c5400a2612686b463f3';

@ProviderFor(ruleStore)
final ruleStoreProvider = RuleStoreProvider._();

final class RuleStoreProvider
    extends $FunctionalProvider<RuleStore, RuleStore, RuleStore>
    with $Provider<RuleStore> {
  RuleStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ruleStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ruleStoreHash();

  @$internal
  @override
  $ProviderElement<RuleStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RuleStore create(Ref ref) {
    return ruleStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RuleStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RuleStore>(value),
    );
  }
}

String _$ruleStoreHash() => r'10b62ad1b9fc446410abea78e65076d36a86c523';

/// Three-source (`cnb.cool -> Gitee -> GitHub`) app and rule update service
/// (docs/architecture.md §11.2, §13.2).

@ProviderFor(multiSourceUpdater)
final multiSourceUpdaterProvider = MultiSourceUpdaterProvider._();

/// Three-source (`cnb.cool -> Gitee -> GitHub`) app and rule update service
/// (docs/architecture.md §11.2, §13.2).

final class MultiSourceUpdaterProvider
    extends
        $FunctionalProvider<
          MultiSourceUpdater,
          MultiSourceUpdater,
          MultiSourceUpdater
        >
    with $Provider<MultiSourceUpdater> {
  /// Three-source (`cnb.cool -> Gitee -> GitHub`) app and rule update service
  /// (docs/architecture.md §11.2, §13.2).
  MultiSourceUpdaterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'multiSourceUpdaterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$multiSourceUpdaterHash();

  @$internal
  @override
  $ProviderElement<MultiSourceUpdater> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MultiSourceUpdater create(Ref ref) {
    return multiSourceUpdater(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MultiSourceUpdater value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MultiSourceUpdater>(value),
    );
  }
}

String _$multiSourceUpdaterHash() =>
    r'e76ecb12c114b881ac16e984d83e99e8d07c1c16';

/// Stream of [AppUpdateState] transitions for Settings › About and update UI.

@ProviderFor(appUpdateState)
final appUpdateStateProvider = AppUpdateStateProvider._();

/// Stream of [AppUpdateState] transitions for Settings › About and update UI.

final class AppUpdateStateProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppUpdateState>,
          AppUpdateState,
          Stream<AppUpdateState>
        >
    with $FutureModifier<AppUpdateState>, $StreamProvider<AppUpdateState> {
  /// Stream of [AppUpdateState] transitions for Settings › About and update UI.
  AppUpdateStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appUpdateStateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appUpdateStateHash();

  @$internal
  @override
  $StreamProviderElement<AppUpdateState> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<AppUpdateState> create(Ref ref) {
    return appUpdateState(ref);
  }
}

String _$appUpdateStateHash() => r'9fe36a01a71f1357f0149ce320e75dd5de56291f';

/// Active reader rule versions and last OTA update check timestamp for the
/// Settings › About section.

@ProviderFor(ruleStoreStatus)
final ruleStoreStatusProvider = RuleStoreStatusProvider._();

/// Active reader rule versions and last OTA update check timestamp for the
/// Settings › About section.

final class RuleStoreStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<RuleStoreStatus>,
          RuleStoreStatus,
          Stream<RuleStoreStatus>
        >
    with $FutureModifier<RuleStoreStatus>, $StreamProvider<RuleStoreStatus> {
  /// Active reader rule versions and last OTA update check timestamp for the
  /// Settings › About section.
  RuleStoreStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ruleStoreStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ruleStoreStatusHash();

  @$internal
  @override
  $StreamProviderElement<RuleStoreStatus> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<RuleStoreStatus> create(Ref ref) {
    return ruleStoreStatus(ref);
  }
}

String _$ruleStoreStatusHash() => r'4d1cf7601dc81f61f5c6678baae277574bef4f5f';

/// Manual rule update check action for Settings › About.
///
/// Checks [useFakeDataProvider] before reading [multiSourceUpdaterProvider] so
/// fake-data mode and widget tests never open Drift ([AppDatabase]).

@ProviderFor(checkRuleUpdates)
final checkRuleUpdatesProvider = CheckRuleUpdatesProvider._();

/// Manual rule update check action for Settings › About.
///
/// Checks [useFakeDataProvider] before reading [multiSourceUpdaterProvider] so
/// fake-data mode and widget tests never open Drift ([AppDatabase]).

final class CheckRuleUpdatesProvider
    extends
        $FunctionalProvider<
          CheckRuleUpdatesAction,
          CheckRuleUpdatesAction,
          CheckRuleUpdatesAction
        >
    with $Provider<CheckRuleUpdatesAction> {
  /// Manual rule update check action for Settings › About.
  ///
  /// Checks [useFakeDataProvider] before reading [multiSourceUpdaterProvider] so
  /// fake-data mode and widget tests never open Drift ([AppDatabase]).
  CheckRuleUpdatesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkRuleUpdatesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkRuleUpdatesHash();

  @$internal
  @override
  $ProviderElement<CheckRuleUpdatesAction> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CheckRuleUpdatesAction create(Ref ref) {
    return checkRuleUpdates(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CheckRuleUpdatesAction value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CheckRuleUpdatesAction>(value),
    );
  }
}

String _$checkRuleUpdatesHash() => r'54346c2c204059e4e219df70f8f7a3c203a31916';

@ProviderFor(readerService)
final readerServiceProvider = ReaderServiceProvider._();

final class ReaderServiceProvider
    extends $FunctionalProvider<ReaderService, ReaderService, ReaderService>
    with $Provider<ReaderService> {
  ReaderServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'readerServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$readerServiceHash();

  @$internal
  @override
  $ProviderElement<ReaderService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReaderService create(Ref ref) {
    return readerService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReaderService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReaderService>(value),
    );
  }
}

String _$readerServiceHash() => r'19de7690769aab515bcc765f43ca34bb4e0f7627';

@ProviderFor(driftDeviceSettingsStore)
final driftDeviceSettingsStoreProvider = DriftDeviceSettingsStoreProvider._();

final class DriftDeviceSettingsStoreProvider
    extends
        $FunctionalProvider<
          DriftDeviceSettingsStore,
          DriftDeviceSettingsStore,
          DriftDeviceSettingsStore
        >
    with $Provider<DriftDeviceSettingsStore> {
  DriftDeviceSettingsStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'driftDeviceSettingsStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$driftDeviceSettingsStoreHash();

  @$internal
  @override
  $ProviderElement<DriftDeviceSettingsStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DriftDeviceSettingsStore create(Ref ref) {
    return driftDeviceSettingsStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DriftDeviceSettingsStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DriftDeviceSettingsStore>(value),
    );
  }
}

String _$driftDeviceSettingsStoreHash() =>
    r'7815f38d4bae467918318e8dae2a94fa21957af7';

@ProviderFor(deviceSettingsStore)
final deviceSettingsStoreProvider = DeviceSettingsStoreProvider._();

final class DeviceSettingsStoreProvider
    extends
        $FunctionalProvider<
          DeviceSettingsStore,
          DeviceSettingsStore,
          DeviceSettingsStore
        >
    with $Provider<DeviceSettingsStore> {
  DeviceSettingsStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceSettingsStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceSettingsStoreHash();

  @$internal
  @override
  $ProviderElement<DeviceSettingsStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DeviceSettingsStore create(Ref ref) {
    return deviceSettingsStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceSettingsStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceSettingsStore>(value),
    );
  }
}

String _$deviceSettingsStoreHash() =>
    r'd5fa328fb3c228809e0c17706bf1b12add98d294';

@ProviderFor(credentialVault)
final credentialVaultProvider = CredentialVaultProvider._();

final class CredentialVaultProvider
    extends
        $FunctionalProvider<CredentialVault, CredentialVault, CredentialVault>
    with $Provider<CredentialVault> {
  CredentialVaultProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'credentialVaultProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$credentialVaultHash();

  @$internal
  @override
  $ProviderElement<CredentialVault> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CredentialVault create(Ref ref) {
    return credentialVault(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CredentialVault value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CredentialVault>(value),
    );
  }
}

String _$credentialVaultHash() => r'609158cb3ecbd7d19c638843187d461362146d6a';

/// On-device Keychain store for L1 direct-read secrets (VPN subscription URLs
/// and DeepSeek API keys, docs/architecture.md §13.2.4).

@ProviderFor(directSecretVault)
final directSecretVaultProvider = DirectSecretVaultProvider._();

/// On-device Keychain store for L1 direct-read secrets (VPN subscription URLs
/// and DeepSeek API keys, docs/architecture.md §13.2.4).

final class DirectSecretVaultProvider
    extends
        $FunctionalProvider<
          DirectSecretVault,
          DirectSecretVault,
          DirectSecretVault
        >
    with $Provider<DirectSecretVault> {
  /// On-device Keychain store for L1 direct-read secrets (VPN subscription URLs
  /// and DeepSeek API keys, docs/architecture.md §13.2.4).
  DirectSecretVaultProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'directSecretVaultProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$directSecretVaultHash();

  @$internal
  @override
  $ProviderElement<DirectSecretVault> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DirectSecretVault create(Ref ref) {
    return directSecretVault(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DirectSecretVault value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DirectSecretVault>(value),
    );
  }
}

String _$directSecretVaultHash() => r'b7fb949c82b460311cb158c51bd5375d65fa7fd0';

/// The device time zone reminders are placed in (IANA id from the OS).

@ProviderFor(deviceTimeZone)
final deviceTimeZoneProvider = DeviceTimeZoneProvider._();

/// The device time zone reminders are placed in (IANA id from the OS).

final class DeviceTimeZoneProvider
    extends $FunctionalProvider<DeviceTimeZone, DeviceTimeZone, DeviceTimeZone>
    with $Provider<DeviceTimeZone> {
  /// The device time zone reminders are placed in (IANA id from the OS).
  DeviceTimeZoneProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceTimeZoneProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceTimeZoneHash();

  @$internal
  @override
  $ProviderElement<DeviceTimeZone> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DeviceTimeZone create(Ref ref) {
    return deviceTimeZone(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceTimeZone value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceTimeZone>(value),
    );
  }
}

String _$deviceTimeZoneHash() => r'73598d2f81566f398926a5f499c186d9fa303ae5';

@ProviderFor(reminderScheduler)
final reminderSchedulerProvider = ReminderSchedulerProvider._();

final class ReminderSchedulerProvider
    extends
        $FunctionalProvider<
          ReminderScheduler,
          ReminderScheduler,
          ReminderScheduler
        >
    with $Provider<ReminderScheduler> {
  ReminderSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSchedulerHash();

  @$internal
  @override
  $ProviderElement<ReminderScheduler> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReminderScheduler create(Ref ref) {
    return reminderScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderScheduler>(value),
    );
  }
}

String _$reminderSchedulerHash() => r'42ea151fddd4c32c829d693fd8af8dcf8bef6972';

@ProviderFor(reminderService)
final reminderServiceProvider = ReminderServiceProvider._();

final class ReminderServiceProvider
    extends
        $FunctionalProvider<ReminderService, ReminderService, ReminderService>
    with $Provider<ReminderService> {
  ReminderServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderServiceHash();

  @$internal
  @override
  $ProviderElement<ReminderService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReminderService create(Ref ref) {
    return reminderService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderService>(value),
    );
  }
}

String _$reminderServiceHash() => r'025acf7608b6672b703df5f252b41bcee9a3ff6a';

/// Subscription ids emitted when the user taps a local notification
/// (§8, docs/design/04 §5). Empty on fake data unless overridden in tests.

@ProviderFor(reminderOpenRequests)
final reminderOpenRequestsProvider = ReminderOpenRequestsProvider._();

/// Subscription ids emitted when the user taps a local notification
/// (§8, docs/design/04 §5). Empty on fake data unless overridden in tests.

final class ReminderOpenRequestsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          Stream<List<String>>
        >
    with $FutureModifier<List<String>>, $StreamProvider<List<String>> {
  /// Subscription ids emitted when the user taps a local notification
  /// (§8, docs/design/04 §5). Empty on fake data unless overridden in tests.
  ReminderOpenRequestsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderOpenRequestsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderOpenRequestsHash();

  @$internal
  @override
  $StreamProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<String>> create(Ref ref) {
    return reminderOpenRequests(ref);
  }
}

String _$reminderOpenRequestsHash() =>
    r'df260bcc5ac09560b142de95569c78d7e575be14';

/// Back-end housekeeping (see [BackendLifecycle]); null on fake data.
/// Read once from `main`.

@ProviderFor(backendLifecycle)
final backendLifecycleProvider = BackendLifecycleProvider._();

/// Back-end housekeeping (see [BackendLifecycle]); null on fake data.
/// Read once from `main`.

final class BackendLifecycleProvider
    extends
        $FunctionalProvider<
          BackendLifecycle?,
          BackendLifecycle?,
          BackendLifecycle?
        >
    with $Provider<BackendLifecycle?> {
  /// Back-end housekeeping (see [BackendLifecycle]); null on fake data.
  /// Read once from `main`.
  BackendLifecycleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backendLifecycleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backendLifecycleHash();

  @$internal
  @override
  $ProviderElement<BackendLifecycle?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackendLifecycle? create(Ref ref) {
    return backendLifecycle(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackendLifecycle? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackendLifecycle?>(value),
    );
  }
}

String _$backendLifecycleHash() => r'a3b9e2778edaaa419fd47a6b0ec7d0038420b716';
