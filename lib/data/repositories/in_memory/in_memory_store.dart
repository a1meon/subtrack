import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/subscription.dart';
import '../../../domain/entities/subscription_category.dart';
import '../../../domain/services/clock.dart';
import 'sample_data.dart';

/// Shared mutable state behind the `InMemory*` fakes.
///
/// Front-end only: lets pages be built before drift/Supabase exist (§13).
/// Nothing is persisted; data resets on every launch.
class InMemoryStore {
  InMemoryStore({required this.clock, bool seed = true}) {
    if (seed) {
      final data = SampleData(clock.today());
      platforms.addAll(data.platforms);
      accounts.addAll(data.accounts);
      subscriptions.addAll(data.subscriptions);
    }
  }

  final Clock clock;
  final Uuid uuid = const Uuid();
  final List<Platform> platforms = [];
  final List<Account> accounts = [];
  final List<Subscription> subscriptions = [];

  final StreamController<void> _changes = StreamController<void>.broadcast();

  Set<String> initialSubscriptionFields(String accountId) {
    final id = accounts.where((a) => a.id == accountId).firstOrNull?.platformId;
    final p = platforms.where((p) => p.id == id && p.isCustom).firstOrNull;
    return SubscriptionCategory.initialFields(p?.category);
  }

  /// Notifies all watchers after a mutation.
  void notify() => _changes.add(null);

  /// Emits `read()` now and after every [notify].
  Stream<T> watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  Future<void> dispose() => _changes.close();
}
