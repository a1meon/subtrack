import 'dart:async';

import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:system_time_events/system_time_events.dart';

import '../data/local/app_database.dart';
import '../data/local/drift_account_repository.dart';
import '../data/local/drift_cost_summary_service.dart';
import '../data/local/drift_device_settings_store.dart';
import '../data/local/drift_platform_repository.dart';
import '../data/local/drift_subscription_repository.dart';
import '../data/local/keychain_credential_vault.dart';
import '../data/local/keychain_direct_secret_vault.dart';
import '../data/local/platform_catalog_loader.dart';
import '../data/local/session_webview_cleaner.dart';
import '../data/remote/local_only_sync_service.dart';
import '../data/remote/supabase_client.dart';
import '../data/remote/supabase_sync_gateway.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/cost_summary_service.dart';
import '../data/repositories/credential_vault.dart';
import '../data/repositories/device_settings_store.dart';
import '../data/repositories/direct_secret_vault.dart';
import '../data/repositories/in_memory/in_memory_account_repository.dart';
import '../data/repositories/in_memory/in_memory_cost_summary_service.dart';
import '../data/repositories/in_memory/in_memory_credential_vault.dart';
import '../data/repositories/in_memory/in_memory_device_settings_store.dart';
import '../data/repositories/in_memory/in_memory_direct_secret_vault.dart';
import '../data/repositories/in_memory/in_memory_platform_repository.dart';
import '../data/repositories/in_memory/in_memory_reader_service.dart';
import '../data/repositories/in_memory/in_memory_reminder_service.dart';
import '../data/repositories/in_memory/in_memory_store.dart';
import '../data/repositories/in_memory/in_memory_subscription_repository.dart';
import '../data/repositories/in_memory/in_memory_sync_service.dart';
import '../data/repositories/platform_repository.dart';
import '../data/repositories/reader_service.dart';
import '../data/repositories/reminder_service.dart';
import '../data/repositories/subscription_repository.dart';
import '../data/repositories/sync_service.dart';
import '../data/sync/sync_engine.dart';
import '../domain/services/clock.dart';
import '../reader/rule_engine/step_executor.dart';
import '../reader/rule_reader_service.dart';
import '../reader/rule_store.dart';
import '../reader/rule_verifier.dart';
import '../reminders/device_clock.dart';
import '../reminders/device_time_zone.dart';
import '../reminders/local_notifications_gateway.dart';
import '../reminders/reminder_scheduler.dart';
import 'backend_lifecycle.dart';
import 'env.dart';
import 'system_proxy_http_overrides.dart';

part 'di.g.dart';

// Dependency injection (docs/architecture.md §13). The UI depends only on
// the interface-typed providers. Local data (B1), cloud sync (B2/B3),
// reminders (B4) and the reader (B6) use the real implementations unless
// `--dart-define=SUBTRACK_FAKE_DATA=true`; when Supabase is unconfigured,
// sync falls back to LocalOnlySyncService.

@Riverpod(keepAlive: true)
Clock clock(Ref ref) => DeviceClock(ref.watch(deviceTimeZoneProvider));

/// `--dart-define=SUBTRACK_FAKE_DATA=true` (see [AppEnv.useFakeData]);
/// widget tests override it with `true`.
@Riverpod(keepAlive: true)
bool useFakeData(Ref ref) => AppEnv.useFakeData;

/// Shared state of the in-memory fakes (fake-data mode only).
@Riverpod(keepAlive: true)
InMemoryStore inMemoryStore(Ref ref) {
  final store = InMemoryStore(clock: ref.watch(clockProvider));
  ref.onDispose(store.dispose);
  return store;
}

@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
}

@Riverpod(keepAlive: true)
PlatformRepository platformRepository(Ref ref) {
  if (ref.watch(useFakeDataProvider)) {
    return InMemoryPlatformRepository(ref.watch(inMemoryStoreProvider));
  }
  final rules = ref.watch(ruleStoreProvider);
  return DriftPlatformRepository(
    db: ref.watch(appDatabaseProvider),
    loadBuiltIns: () async {
      final verified = await rules.loadVerifiedCatalog();
      final catalog =
          verified ?? await const PlatformCatalogLoader().load(rootBundle);
      return [for (final e in catalog) e.toPlatform()];
    },
    clock: ref.watch(clockProvider),
  );
}

@Riverpod(keepAlive: true)
DriftAccountRepository driftAccountRepository(Ref ref) =>
    DriftAccountRepository(
      db: ref.watch(appDatabaseProvider),
      sessionCleaner: const SessionWebViewCleaner(),
      clock: ref.watch(clockProvider),
      directSecretVault: ref.watch(directSecretVaultProvider),
    );

@Riverpod(keepAlive: true)
AccountRepository accountRepository(Ref ref) => ref.watch(useFakeDataProvider)
    ? InMemoryAccountRepository(ref.watch(inMemoryStoreProvider))
    : ref.watch(driftAccountRepositoryProvider);

@Riverpod(keepAlive: true)
DriftSubscriptionRepository driftSubscriptionRepository(Ref ref) =>
    DriftSubscriptionRepository(
      db: ref.watch(appDatabaseProvider),
      platforms: ref.watch(platformRepositoryProvider),
      clock: ref.watch(clockProvider),
      timeZone: ref.watch(deviceTimeZoneProvider),
    );

@Riverpod(keepAlive: true)
SubscriptionRepository subscriptionRepository(Ref ref) =>
    ref.watch(useFakeDataProvider)
    ? InMemorySubscriptionRepository(ref.watch(inMemoryStoreProvider))
    : ref.watch(driftSubscriptionRepositoryProvider);

@Riverpod(keepAlive: true)
CostSummaryService costSummaryService(Ref ref) => ref.watch(useFakeDataProvider)
    ? InMemoryCostSummaryService(ref.watch(inMemoryStoreProvider))
    : DriftCostSummaryService(ref.watch(driftSubscriptionRepositoryProvider));

@Riverpod(keepAlive: true)
SyncEngine? syncEngine(Ref ref) {
  final client = SupabaseBootstrap.clientOrNull;
  if (!AppEnv.hasSupabase || client == null) return null;
  final gateway = SupabaseSyncGateway(client);
  final engine = SyncEngine(
    db: ref.watch(appDatabaseProvider),
    auth: gateway,
    remote: gateway,
    clock: ref.watch(clockProvider),
    sessionCleaner: const SessionWebViewCleaner(),
  );
  ref.onDispose(engine.dispose);
  return engine;
}

@Riverpod(keepAlive: true)
SyncService syncService(Ref ref) {
  if (ref.watch(useFakeDataProvider)) {
    final service = InMemorySyncService(clock: ref.watch(clockProvider));
    ref.onDispose(service.dispose);
    return service;
  }
  return ref.watch(syncEngineProvider) ?? const LocalOnlySyncService();
}

/// `--dart-define=READ_DEMO=<FakeReadOutcome name>` picks what the fake
/// reader returns (ok, partial, needsLogin, ruleError, unsupported,
/// noSubscription, timeout), so every read-flow state can be shown.
const _readDemo = String.fromEnvironment('READ_DEMO', defaultValue: 'ok');

@Riverpod(keepAlive: true)
RuleVerifier ruleVerifier(Ref ref) => RuleVerifier();

@Riverpod(keepAlive: true)
RuleStore ruleStore(Ref ref) {
  final store = RuleStore(
    verifier: ref.watch(ruleVerifierProvider),
    bundleLoader: AssetRuleBundleLoader(rootBundle),
    cache: DeviceSettingsRuleCache(ref.watch(driftDeviceSettingsStoreProvider)),
    remoteFetcher: AppEnv.hasSupabase
        ? HttpRemoteRuleFetcher.supabaseBucket(AppEnv.supabaseUrl)
        : null,
    clock: ref.watch(clockProvider),
    appVersion: '0.1.0',
  );
  ref.onDispose(store.dispose);
  return store;
}

/// Active reader rule versions and last OTA update check timestamp for the
/// Settings › About section.
@Riverpod(keepAlive: true)
Stream<RuleStoreStatus> ruleStoreStatus(Ref ref) {
  if (ref.watch(useFakeDataProvider)) {
    return Stream.value(
      RuleStoreStatus(
        versions: const {
          'bilibili': 1,
          'chatgpt': 1,
          'claude': 1,
          'cursor': 1,
          'midjourney': 1,
          'netflix': 1,
          'perplexity': 1,
          'runninghub': 1,
          'spotify': 1,
        },
      ),
    );
  }
  return ref.watch(ruleStoreProvider).watchStatus();
}

/// Callback invoked by the manual 「检查规则更新」 button in Settings › About.
typedef CheckRuleUpdatesAction = Future<RuleRefreshReport> Function();

/// Manual rule update check action for Settings › About.
///
/// Checks [useFakeDataProvider] before reading [ruleStoreProvider] so
/// fake-data mode and widget tests never open Drift ([AppDatabase]).
@riverpod
CheckRuleUpdatesAction checkRuleUpdates(Ref ref) {
  if (ref.watch(useFakeDataProvider)) {
    return () async => const RuleRefreshReport(skippedReason: 'fake_data');
  }
  final store = ref.watch(ruleStoreProvider);
  return () => store.checkForUpdates(force: true);
}

@Riverpod(keepAlive: true)
ReaderService readerService(Ref ref) {
  if (ref.watch(useFakeDataProvider)) {
    return InMemoryReaderService(
      ref.watch(inMemoryStoreProvider),
      outcome:
          FakeReadOutcome.values.asNameMap()[_readDemo] ?? FakeReadOutcome.ok,
      latency: const Duration(milliseconds: 1500),
    );
  }
  return RuleReaderService(
    db: ref.watch(appDatabaseProvider),
    ruleStore: ref.watch(ruleStoreProvider),
    stepExecutor: const SessionWebViewStepExecutor(),
    clock: ref.watch(clockProvider),
    directSecretVault: ref.watch(directSecretVaultProvider),
    platforms: ref.watch(platformRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
DriftDeviceSettingsStore driftDeviceSettingsStore(Ref ref) =>
    DriftDeviceSettingsStore(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
DeviceSettingsStore deviceSettingsStore(Ref ref) {
  if (ref.watch(useFakeDataProvider)) {
    final store = InMemoryDeviceSettingsStore();
    ref.onDispose(store.dispose);
    return store;
  }
  return ref.watch(driftDeviceSettingsStoreProvider);
}

@Riverpod(keepAlive: true)
CredentialVault credentialVault(Ref ref) {
  final clock = ref.watch(clockProvider);
  if (ref.watch(useFakeDataProvider)) {
    final vault = InMemoryCredentialVault(clock: clock);
    ref.onDispose(vault.dispose);
    return vault;
  }
  final vault = KeychainCredentialVault(clock: clock);
  ref.onDispose(vault.dispose);
  return vault;
}

/// On-device Keychain store for L1 direct-read secrets (VPN subscription URLs
/// and DeepSeek API keys, docs/architecture.md §13.2.4).
@Riverpod(keepAlive: true)
DirectSecretVault directSecretVault(Ref ref) {
  if (ref.watch(useFakeDataProvider)) {
    return InMemoryDirectSecretVault();
  }
  return KeychainDirectSecretVault();
}

/// The device time zone reminders are placed in (IANA id from the OS).
@Riverpod(keepAlive: true)
DeviceTimeZone deviceTimeZone(Ref ref) {
  final zone = DeviceTimeZone(
    readIdentifier: const SystemTimeEvents().currentTimeZone,
  );
  ref.onDispose(zone.dispose);
  return zone;
}

@Riverpod(keepAlive: true)
ReminderScheduler reminderScheduler(Ref ref) {
  final subscriptions = ref.watch(driftSubscriptionRepositoryProvider);
  final scheduler = ReminderScheduler(
    subscriptions: subscriptions,
    settings: ref.watch(driftDeviceSettingsStoreProvider),
    gateway: LocalNotificationsGateway(),
    clock: ref.watch(clockProvider),
    timeZone: ref.watch(deviceTimeZoneProvider),
    renew: (id) async {
      await subscriptions.renewOnePeriod(id);
    },
  );
  ref.onDispose(scheduler.dispose);
  return scheduler;
}

@Riverpod(keepAlive: true)
ReminderService reminderService(Ref ref) => ref.watch(useFakeDataProvider)
    ? InMemoryReminderService()
    : ref.watch(reminderSchedulerProvider);

/// Subscription ids emitted when the user taps a local notification
/// (§8, docs/design/04 §5). Empty on fake data unless overridden in tests.
@Riverpod(keepAlive: true)
Stream<List<String>> reminderOpenRequests(Ref ref) =>
    ref.watch(useFakeDataProvider)
    ? const Stream.empty()
    : ref.watch(reminderSchedulerProvider).openRequests;

/// Back-end housekeeping (see [BackendLifecycle]); null on fake data.
/// Read once from `main`.
@Riverpod(keepAlive: true)
BackendLifecycle? backendLifecycle(Ref ref) {
  if (ref.watch(useFakeDataProvider)) return null;
  final subscriptions = ref.watch(driftSubscriptionRepositoryProvider);
  final reminders = ref.watch(reminderSchedulerProvider);
  final timeZone = ref.watch(deviceTimeZoneProvider);
  final sync = ref.watch(syncEngineProvider);
  final rules = ref.watch(ruleStoreProvider);
  final lifecycle = BackendLifecycle(
    rollOverdue: () async {
      await subscriptions.rollOverdue();
    },
    purgeDeleted: subscriptions.purgeDeleted,
    startReminders: reminders.start,
    rescheduleAll: reminders.rescheduleAll,
    refreshTimeZone: () async {
      await timeZone.refresh();
    },
    startSync: sync?.start,
    onSyncResume: sync?.onResumed,
    refreshSystemProxy: SystemProxyHttpOverrides.refreshInstalled,
    checkRuleUpdates: () async {
      await rules.checkForUpdates();
    },
    systemTimeChanges: const SystemTimeEvents().changes,
  );
  ref.onDispose(lifecycle.dispose);
  unawaited(lifecycle.start());
  return lifecycle;
}
