import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/local/app_database.dart';
import '../data/local/device_settings_store.dart';
import '../data/local/drift_account_repository.dart';
import '../data/local/drift_cost_summary_service.dart';
import '../data/local/drift_platform_repository.dart';
import '../data/local/drift_subscription_repository.dart';
import '../data/local/platform_catalog_loader.dart';
import '../data/local/session_webview_cleaner.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/cost_summary_service.dart';
import '../data/repositories/in_memory/in_memory_reader_service.dart';
import '../data/repositories/in_memory/in_memory_sync_service.dart';
import '../data/repositories/platform_repository.dart';
import '../data/repositories/reader_service.dart';
import '../data/repositories/reminder_service.dart';
import '../data/repositories/subscription_repository.dart';
import '../data/repositories/sync_service.dart';
import '../domain/services/clock.dart';
import '../domain/services/system_clock.dart';
import '../reminders/local_notifications_gateway.dart';
import '../reminders/reminder_scheduler.dart';
import '../shared/app_logger.dart';

part 'di.g.dart';

// Dependency injection (docs/architecture.md §13). The UI depends only on
// the interface-typed providers. Local data (B1) and reminders (B4) use the
// real implementations; sync (B2/B3) and the reader (B6) are still the
// InMemory* fakes. Widget tests override providers with fakes.

@Riverpod(keepAlive: true)
Clock clock(Ref ref) => const SystemClock();

@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
}

@Riverpod(keepAlive: true)
PlatformRepository platformRepository(Ref ref) => DriftPlatformRepository(
  db: ref.watch(appDatabaseProvider),
  loadBuiltIns: () async => [
    for (final e in await const PlatformCatalogLoader().load(rootBundle))
      e.toPlatform(),
  ],
  clock: ref.watch(clockProvider),
);

@Riverpod(keepAlive: true)
DriftAccountRepository driftAccountRepository(Ref ref) =>
    DriftAccountRepository(
      db: ref.watch(appDatabaseProvider),
      sessionCleaner: const SessionWebViewCleaner(),
      clock: ref.watch(clockProvider),
    );

@Riverpod(keepAlive: true)
AccountRepository accountRepository(Ref ref) =>
    ref.watch(driftAccountRepositoryProvider);

@Riverpod(keepAlive: true)
DriftSubscriptionRepository driftSubscriptionRepository(Ref ref) =>
    DriftSubscriptionRepository(
      db: ref.watch(appDatabaseProvider),
      platforms: ref.watch(platformRepositoryProvider),
      clock: ref.watch(clockProvider),
    );

@Riverpod(keepAlive: true)
SubscriptionRepository subscriptionRepository(Ref ref) =>
    ref.watch(driftSubscriptionRepositoryProvider);

@Riverpod(keepAlive: true)
CostSummaryService costSummaryService(Ref ref) =>
    DriftCostSummaryService(ref.watch(driftSubscriptionRepositoryProvider));

@Riverpod(keepAlive: true)
SyncService syncService(Ref ref) => InMemorySyncService();

@Riverpod(keepAlive: true)
ReaderService readerService(Ref ref) => InMemoryReaderService();

@Riverpod(keepAlive: true)
ReminderScheduler reminderScheduler(Ref ref) {
  final subscriptions = ref.watch(driftSubscriptionRepositoryProvider);
  final scheduler = ReminderScheduler(
    subscriptions: subscriptions,
    settings: DeviceSettingsStore(ref.watch(appDatabaseProvider)),
    gateway: LocalNotificationsGateway(),
    clock: ref.watch(clockProvider),
    renew: (id) async {
      await subscriptions.renewOnePeriod(id);
    },
  );
  ref.onDispose(scheduler.dispose);
  return scheduler;
}

@Riverpod(keepAlive: true)
ReminderService reminderService(Ref ref) =>
    ref.watch(reminderSchedulerProvider);

/// Back-end housekeeping (§3.2, §5, §8): on launch and on every return to
/// the foreground roll overdue subscriptions forward, purge old soft
/// deletes and reschedule reminders. Read once from `main`.
@Riverpod(keepAlive: true)
BackendLifecycle backendLifecycle(Ref ref) {
  final lifecycle = BackendLifecycle(
    subscriptions: ref.watch(driftSubscriptionRepositoryProvider),
    reminders: ref.watch(reminderSchedulerProvider),
  );
  ref.onDispose(lifecycle.dispose);
  unawaited(lifecycle.start());
  return lifecycle;
}

/// See [backendLifecycle].
class BackendLifecycle {
  BackendLifecycle({required this._subscriptions, required this._reminders});

  final DriftSubscriptionRepository _subscriptions;
  final ReminderScheduler _reminders;
  AppLifecycleListener? _listener;

  Future<void> start() async {
    _listener = AppLifecycleListener(onResume: () => unawaited(_refresh()));
    await _guard(() async {
      await _subscriptions.rollOverdue();
      await _subscriptions.purgeDeleted();
      await _reminders.start();
    });
  }

  Future<void> _refresh() => _guard(() async {
    await _subscriptions.rollOverdue();
    await _reminders.rescheduleAll();
  });

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on Object catch (e) {
      appLogger.e('Back-end housekeeping failed: $e');
    }
  }

  void dispose() => _listener?.dispose();
}
