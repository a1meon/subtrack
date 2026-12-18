import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/local/drift_account_repository.dart';
import 'package:subtrack/data/local/drift_platform_repository.dart';
import 'package:subtrack/data/local/drift_subscription_repository.dart';
import 'package:subtrack/data/local/session_cleaner.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/services/clock.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

class FakeSessionCleaner implements SessionCleaner {
  final cleared = <String>[];
  bool fail = false;

  @override
  Future<void> clear(String sessionKey) async {
    if (fail) throw StateError('in use');
    cleared.add(sessionKey);
  }
}

/// Mutable clock for tests.
class TestClock implements Clock {
  TestClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;

  @override
  LocalDate today() => LocalDate.fromDateTime(current);
}

const chatgpt = Platform(
  id: 'chatgpt',
  name: 'ChatGPT',
  monogram: 'G',
  colorLight: '#10A37F',
  colorDark: '#0E8F70',
  category: PlatformCategory.aiTools,
  supportsWebReader: true,
);

/// An in-memory database with the drift repositories wired together.
class LocalTestEnv {
  LocalTestEnv({DateTime? now})
    : clock = TestClock(now ?? DateTime(2026, 12, 17, 10)) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    platforms = DriftPlatformRepository(
      db: db,
      loadBuiltIns: () async => const [chatgpt],
      clock: clock,
    );
    accounts = DriftAccountRepository(
      db: db,
      sessionCleaner: cleaner,
      clock: clock,
    );
    subscriptions = DriftSubscriptionRepository(
      db: db,
      platforms: platforms,
      clock: clock,
      today: () async* {
        yield clock.today();
        yield* dayChanges.stream;
      },
    );
  }

  final TestClock clock;
  final cleaner = FakeSessionCleaner();
  final dayChanges = StreamController<LocalDate>.broadcast();

  /// Moves the clock and announces the new day to open streams.
  void advanceTo(DateTime now) {
    clock.current = now;
    dayChanges.add(clock.today());
  }

  late final AppDatabase db;
  late final DriftPlatformRepository platforms;
  late final DriftAccountRepository accounts;
  late final DriftSubscriptionRepository subscriptions;

  Future<void> dispose() async {
    await dayChanges.close();
    await db.close();
  }
}
