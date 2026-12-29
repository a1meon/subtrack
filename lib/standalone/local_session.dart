import 'dart:async';
import 'dart:io' show Directory, File;
import 'dart:io' as device show Platform;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/appearance.dart';
import '../app/di.dart';
import '../app/env.dart';
import '../data/local/app_database.dart';
import '../data/local/drift_account_repository.dart';
import '../data/local/drift_cost_summary_service.dart';
import '../data/local/drift_platform_repository.dart';
import '../data/local/platform_catalog_loader.dart';
import '../data/local/session_cleaner.dart';
import '../data/remote/local_only_sync_service.dart';
import '../data/sync/sync_engine.dart';
import '../domain/entities/platform.dart';
import '../domain/services/system_clock.dart';
import '../features/settings/sync_preview.dart';
import '../reminders/device_time_zone.dart';
import 'local_replica.dart';

class _NoWebSessions implements SessionCleaner {
  const _NoWebSessions();
  @override
  Future<void> clear(String sessionKey) async {}
}

Future<List<Platform>> manualCatalog() async {
  final entries = await const PlatformCatalogLoader().load(rootBundle);
  return [
    for (final e in entries)
      e.toPlatform().copyWith(
        supportsWebReader: false,
        readChannel: null,
        homepageUrl: null,
      ),
  ];
}

/// The directory comes from this target's native host, never from the
/// production database factory, URL handlers or a user-supplied path.
class LocalSession {
  LocalSession._(
    this.db,
    this._replica,
    this._identity,
    this._engine,
    this.providers,
  );
  final AppDatabase db;
  final LocalReplica? _replica;
  final DemoIdentity? _identity;
  final SyncEngine? _engine;
  // Accessible only to the legacy offline simulation harness.
  LocalReplica get replica => _replica!;
  DemoIdentity get identity => _identity!;
  SyncEngine get engine => _engine!;
  final ProviderContainer providers;

  static Future<LocalSession> open(
    Directory root,
    List<Platform> catalog,
  ) async {
    if (!root.isAbsolute || !await root.exists() || catalog.isEmpty) {
      throw StateError('Local storage is unavailable');
    }
    NativeDatabase openFile(String name) => NativeDatabase(
      File.fromUri(root.uri.resolve(name)),
      setup: (db) {
        db.execute('PRAGMA busy_timeout=3000');
        db.execute('PRAGMA synchronous=FULL');
      },
    );
    final db = AppDatabase(openFile('subscriptions-local.sqlite'));
    final replica = AppEnv.standalonePhone
        ? null
        : LocalReplica(openFile('sync-simulation.sqlite'));
    final auth = AppEnv.standalonePhone ? null : DemoIdentity();
    const clock = SystemClock();
    const cleaner = _NoWebSessions();
    final engine = replica == null || auth == null
        ? null
        : SyncEngine(
            db: db,
            auth: auth,
            remote: replica,
            clock: clock,
            sessionCleaner: cleaner,
          );
    final providers = ProviderContainer(
      overrides: [
        // Native readers, reminders, real login, app updates and credential
        // vaults stay disabled. Only the explicitly listed data stores persist.
        useFakeDataProvider.overrideWithValue(true),
        backendLifecycleProvider.overrideWithValue(null),
        clockProvider.overrideWithValue(clock),
        deviceTimeZoneProvider.overrideWith((ref) {
          final zone = DeviceTimeZone.system();
          ref.onDispose(zone.dispose);
          return zone;
        }),
        appDatabaseProvider.overrideWithValue(db),
        platformRepositoryProvider.overrideWithValue(
          DriftPlatformRepository(
            db: db,
            loadBuiltIns: () async => catalog,
            clock: clock,
          ),
        ),
        driftAccountRepositoryProvider.overrideWithValue(
          DriftAccountRepository(db: db, sessionCleaner: cleaner, clock: clock),
        ),
        accountRepositoryProvider.overrideWith(
          (ref) => ref.watch(driftAccountRepositoryProvider),
        ),
        subscriptionRepositoryProvider.overrideWith(
          (ref) => ref.watch(driftSubscriptionRepositoryProvider),
        ),
        costSummaryServiceProvider.overrideWith(
          (ref) => DriftCostSummaryService(
            ref.watch(driftSubscriptionRepositoryProvider),
          ),
        ),
        deviceSettingsStoreProvider.overrideWith(
          (ref) => ref.watch(driftDeviceSettingsStoreProvider),
        ),
        if (AppEnv.standalonePhone && device.Platform.isIOS) ...[
          reminderServiceProvider.overrideWith(
            (ref) => ref.watch(reminderSchedulerProvider),
          ),
          reminderOpenRequestsProvider.overrideWith(
            (ref) => ref.watch(reminderSchedulerProvider).openRequests,
          ),
        ],
        syncEngineProvider.overrideWithValue(engine),
        syncServiceProvider.overrideWithValue(
          engine ?? const LocalOnlySyncService(),
        ),
        if (engine != null && auth != null && replica != null)
          syncPreviewProvider.overrideWithValue((
            offline: replica.offline,
            connect: () async {
              auth.connect();
              await engine.syncNow();
            },
          )),
      ],
    );
    final session = LocalSession._(db, replica, auth, engine, providers);
    try {
      await db.customSelect('SELECT 1').getSingle();
      // The replica is opened lazily. A broken simulation file must never
      // prevent the user from opening their primary local subscriptions.
      await providers.read(appearanceProvider.notifier).load();
      await providers.read(driftSubscriptionRepositoryProvider).rollOverdue();
      if (AppEnv.standalonePhone && device.Platform.isIOS) {
        try {
          await providers.read(reminderSchedulerProvider).start();
        } on Object {
          // Notification availability must not block access to local data.
        }
      }
      await engine?.start();
      return session;
    } catch (_) {
      await session.close();
      rethrow;
    }
  }

  Future<void> resume() async {
    providers.read(appearanceProvider.notifier).refresh();
    await providers.read(driftSubscriptionRepositoryProvider).rollOverdue();
    if (AppEnv.standalonePhone && device.Platform.isIOS) {
      providers.read(reminderSchedulerProvider).requestReschedule();
    }
    await _engine?.onResumed();
  }

  Future<void> close() async {
    providers.dispose();
    await _engine?.dispose();
    await _replica?.close();
    await db.close();
  }
}
