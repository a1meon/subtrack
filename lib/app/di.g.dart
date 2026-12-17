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

String _$clockHash() => r'55214d6539f7396a3ae1aa23b06eea79fdac0ebe';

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
    r'9e83dc14359f8ef4038ad737143b2f7156051c4e';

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
    r'be0a24976ae8dbc7a2158a6674c2919d89d8a008';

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

String _$accountRepositoryHash() => r'497f05243289e3c63035f3295ae8747d9389abb9';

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
    r'b26ffd564130d9310cf63f2a03580334f62278e9';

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
    r'6a77791be1188aebd2edd12d0a97b15cd53aabcb';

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
    r'fd59952784fabfe6cf4f2baa877c4a04a5cde941';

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

String _$syncServiceHash() => r'9f9bd0f756a96ec83ae3cd1c29d33e30ffb40a51';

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

String _$readerServiceHash() => r'd9070aa844322b6c0d45d388b5248a6ac84deb0a';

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

String _$reminderSchedulerHash() => r'a763e94a05c8e2fb14033c894abc21dc5a88c437';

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

String _$reminderServiceHash() => r'745ab1405cd96d517ddd11e7803ce0c922bd1b51';

/// Back-end housekeeping (§3.2, §5, §8): on launch and on every return to
/// the foreground roll overdue subscriptions forward, purge old soft
/// deletes and reschedule reminders. Read once from `main`.

@ProviderFor(backendLifecycle)
final backendLifecycleProvider = BackendLifecycleProvider._();

/// Back-end housekeeping (§3.2, §5, §8): on launch and on every return to
/// the foreground roll overdue subscriptions forward, purge old soft
/// deletes and reschedule reminders. Read once from `main`.

final class BackendLifecycleProvider
    extends
        $FunctionalProvider<
          BackendLifecycle,
          BackendLifecycle,
          BackendLifecycle
        >
    with $Provider<BackendLifecycle> {
  /// Back-end housekeeping (§3.2, §5, §8): on launch and on every return to
  /// the foreground roll overdue subscriptions forward, purge old soft
  /// deletes and reschedule reminders. Read once from `main`.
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
  $ProviderElement<BackendLifecycle> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackendLifecycle create(Ref ref) {
    return backendLifecycle(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackendLifecycle value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackendLifecycle>(value),
    );
  }
}

String _$backendLifecycleHash() => r'4424a5d47b2a6db3a5aa7c2f23810abcf6b95b37';
