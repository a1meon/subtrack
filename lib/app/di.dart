import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/repositories/account_repository.dart';
import '../data/repositories/cost_summary_service.dart';
import '../data/repositories/in_memory/in_memory_account_repository.dart';
import '../data/repositories/in_memory/in_memory_cost_summary_service.dart';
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
import '../domain/services/clock.dart';
import '../domain/services/system_clock.dart';

part 'di.g.dart';

// Dependency injection (docs/architecture.md §13). The UI depends only on
// these providers. Everything is wired to the InMemory* fakes for now;
// task I1 swaps in drift/Supabase implementations here.

@Riverpod(keepAlive: true)
Clock clock(Ref ref) => const SystemClock();

@Riverpod(keepAlive: true)
InMemoryStore inMemoryStore(Ref ref) {
  final store = InMemoryStore(clock: ref.watch(clockProvider));
  ref.onDispose(store.dispose);
  return store;
}

@Riverpod(keepAlive: true)
PlatformRepository platformRepository(Ref ref) =>
    InMemoryPlatformRepository(ref.watch(inMemoryStoreProvider));

@Riverpod(keepAlive: true)
AccountRepository accountRepository(Ref ref) =>
    InMemoryAccountRepository(ref.watch(inMemoryStoreProvider));

@Riverpod(keepAlive: true)
SubscriptionRepository subscriptionRepository(Ref ref) =>
    InMemorySubscriptionRepository(ref.watch(inMemoryStoreProvider));

@Riverpod(keepAlive: true)
CostSummaryService costSummaryService(Ref ref) =>
    InMemoryCostSummaryService(ref.watch(inMemoryStoreProvider));

@Riverpod(keepAlive: true)
SyncService syncService(Ref ref) => InMemorySyncService();

@Riverpod(keepAlive: true)
ReaderService readerService(Ref ref) => InMemoryReaderService();

@Riverpod(keepAlive: true)
ReminderService reminderService(Ref ref) => InMemoryReminderService();
