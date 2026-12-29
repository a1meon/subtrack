import 'dart:async';

import '../../../domain/entities/account.dart';
import '../../../domain/entities/account_label.dart';
import '../../../domain/entities/data_source.dart';
import '../../../domain/entities/field_conflict.dart';
import '../../../domain/entities/login_spec.dart';
import '../../../domain/entities/read_result.dart';
import '../../../domain/entities/read_status.dart';
import '../../../domain/entities/subscription.dart';
import '../../../domain/entities/subscription_snapshot.dart';
import '../../../domain/value_objects/billing_cycle.dart';
import '../../../domain/value_objects/money.dart';
import '../reader_service.dart';
import 'in_memory_store.dart';

/// What [InMemoryReaderService.refresh] returns, so every read-flow state
/// can be built, tested and screenshotted without B6.
enum FakeReadOutcome {
  /// Plan, price and due date.
  ok,

  /// Plan and due date, price not found.
  partial,
  needsLogin,
  ruleError,
  unsupported,
  noSubscription,

  /// `refresh` throws a [TimeoutException] (network trouble).
  timeout,
}

/// Fake [ReaderService] for front-end development.
///
/// The login page of the fake spec is `https://<homepage host>/login`;
/// any URL whose path starts with `/home` counts as logged in (the fake
/// login web view navigates there).
class InMemoryReaderService implements ReaderService {
  InMemoryReaderService(
    this._store, {
    this.outcome = FakeReadOutcome.ok,
    this.latency = Duration.zero,
  });

  final InMemoryStore _store;

  /// Result of every [refresh].
  FakeReadOutcome outcome;

  /// Simulated time a read takes.
  final Duration latency;

  /// Read values of unresolved conflicts, by subscription id and field.
  final Map<String, Map<String, Object?>> _pending = {};

  @override
  Future<LoginSpec> prepareLogin(String accountId) async {
    final account = _account(accountId);
    final platform = _store.platforms
        .where((p) => p.id == account.platformId)
        .firstOrNull;
    final host =
        Uri.tryParse(platform?.homepageUrl ?? '')?.host ?? 'login.example.com';
    return LoginSpec(
      sessionKey: account.sessionKey,
      loginUrl: Uri.https(host, '/login'),
      allowedHosts: [host],
      isLoggedIn: (url) => url.host == host && url.path.startsWith('/home'),
    );
  }

  @override
  Future<void> logout(String accountId) async {
    _updateAccount(accountId, (a) => a.copyWith(readStatus: ReadStatus.never));
  }

  @override
  Future<ReadResult> refresh(String accountId) async {
    _account(accountId);
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final today = _store.clock.today();
    final ReadResult result = switch (outcome) {
      FakeReadOutcome.ok => ReadResult.ok(
        SubscriptionSnapshot(
          planName: 'Plus',
          accountName: 'demo@example.com',
          nextDueDate: today.addDays(17),
          autoRenew: true,
          priceMinor: 2000,
          currency: 'USD',
        ),
      ),
      FakeReadOutcome.partial => ReadResult.ok(
        SubscriptionSnapshot(
          planName: 'Plus',
          nextDueDate: today.addDays(17),
          autoRenew: true,
        ),
      ),
      FakeReadOutcome.needsLogin => const ReadResult.needsLogin(),
      FakeReadOutcome.ruleError => const ReadResult.ruleError(
        stepId: 'account',
        message: 'selector not found',
      ),
      FakeReadOutcome.unsupported => const ReadResult.unsupported(),
      FakeReadOutcome.noSubscription => const ReadResult.noSubscription(),
      FakeReadOutcome.timeout => throw TimeoutException('fake read'),
    };
    final status = switch (result) {
      ReadOk() || ReadNoSubscription() => ReadStatus.ok,
      ReadNeedsLogin() => ReadStatus.needsLogin,
      ReadRuleError() => ReadStatus.ruleError,
      ReadUnsupported() => ReadStatus.unsupported,
    };
    _updateAccount(
      accountId,
      (a) => a.copyWith(
        readStatus: status,
        lastReadAt: status == ReadStatus.ok ? _store.clock.now() : a.lastReadAt,
      ),
    );
    return result;
  }

  /// Applies [s] to the account's subscriptions (§6 merge rules); creates
  /// a monthly subscription when the account has none yet.
  @override
  Future<List<FieldConflict>> applySnapshot(
    String accountId,
    SubscriptionSnapshot s,
  ) async {
    final account = _account(accountId);
    final label = AccountLabel.fromPlatform(
      account.label,
      s.accountName,
      _store.accounts
          .where((a) => a.platformId == account.platformId)
          .map((a) => a.label),
    );
    if (label != null) {
      _updateAccount(accountId, (a) => a.copyWith(label: label));
    }
    final hasValidPrice =
        s.priceMinor != null &&
        s.priceMinor! >= 0 &&
        s.currency != null &&
        s.currency!.length == 3;
    final read = <String, Object?>{
      'planName': ?s.planName,
      'nextDueDate': ?s.nextDueDate,
      'autoRenew': ?s.autoRenew,
      if (hasValidPrice) 'priceMinor': s.priceMinor,
      if (hasValidPrice) 'currency': s.currency,
    };
    final subs = _store.subscriptions
        .where((x) => x.accountId == accountId && x.deletedAt == null)
        .toList();
    if (subs.isEmpty) {
      final due = s.nextDueDate ?? _store.clock.today();
      final hasPrice = s.priceMinor != null && s.currency != null;
      _store.subscriptions.add(
        Subscription(
          id: _store.uuid.v4(),
          accountId: accountId,
          planName: s.planName ?? '',
          priceMinor: hasPrice ? s.priceMinor : null,
          currency: hasPrice ? s.currency : null,
          cycle: s.cycle ?? BillingCycle.monthly,
          anchorDate: due,
          nextDueDate: due,
          autoRenew: s.autoRenew ?? true,
          source: DataSource.webReader,
          manualFields: _store.initialSubscriptionFields(accountId),
          localUpdatedAt: _store.clock.now(),
        ),
      );
      _store.notify();
      return const [];
    }
    final conflicts = <FieldConflict>[];
    for (final sub in subs) {
      final current = _fields(sub);
      final updates = <String, Object?>{};
      for (final MapEntry(key: field, value: value) in read.entries) {
        if (current[field] == value) continue;
        if (sub.manualFields.contains(field)) {
          final isPrice = field == 'priceMinor';
          final readValue = isPrice
              ? Money(priceMinor: s.priceMinor!, currency: s.currency!)
              : value;
          conflicts.add(
            FieldConflict(
              subscriptionId: sub.id,
              field: field,
              currentValue: isPrice ? sub.price : current[field],
              readValue: readValue,
            ),
          );
          (_pending[sub.id] ??= {})[field] = readValue;
        } else {
          updates[field] = value;
        }
      }
      if (updates.isNotEmpty) _replace(_withFields(sub, updates));
    }
    _store.notify();
    return conflicts;
  }

  @override
  Future<void> resolveConflict(
    String subscriptionId,
    String field, {
    required bool useRead,
  }) async {
    final value = _pending[subscriptionId]?.remove(field);
    if (!useRead || value == null) return;
    final sub = _store.subscriptions
        .where((x) => x.id == subscriptionId)
        .firstOrNull;
    if (sub == null) return;
    final updates = <String, Object?>{};
    if (field == 'priceMinor' && value is Money) {
      updates['priceMinor'] = value.priceMinor;
      if (sub.currency == null) {
        updates['currency'] = value.currency;
      }
    } else {
      updates[field] = value;
    }
    _replace(
      _withFields(
        sub,
        updates,
      ).copyWith(manualFields: {...sub.manualFields}..remove(field)),
    );
    _store.notify();
  }

  Account _account(String id) {
    final a = _store.accounts.where((a) => a.id == id).firstOrNull;
    if (a == null) throw ArgumentError.value(id, 'accountId', 'not found');
    return a;
  }

  void _updateAccount(String id, Account Function(Account) change) {
    final i = _store.accounts.indexWhere((a) => a.id == id);
    if (i < 0) return;
    _store.accounts[i] = change(_store.accounts[i]);
    _store.notify();
  }

  void _replace(Subscription s) {
    final i = _store.subscriptions.indexWhere((e) => e.id == s.id);
    _store.subscriptions[i] = s.copyWith(localUpdatedAt: _store.clock.now());
  }

  static Map<String, Object?> _fields(Subscription s) => {
    'planName': s.planName,
    'nextDueDate': s.nextDueDate,
    'autoRenew': s.autoRenew,
    'priceMinor': s.priceMinor,
    'currency': s.currency,
  };

  /// [s] with [updates] (field → value) applied at once. Price and
  /// currency only change together (both set or both null).
  static Subscription _withFields(
    Subscription s,
    Map<String, Object?> updates,
  ) {
    T pick<T>(String f, T current) =>
        updates.containsKey(f) ? updates[f] as T : current;
    final price = pick<int?>('priceMinor', s.priceMinor);
    final currency = pick<String?>('currency', s.currency);
    final paired = (price == null) == (currency == null);
    return s.copyWith(
      planName: pick('planName', s.planName),
      nextDueDate: pick('nextDueDate', s.nextDueDate),
      autoRenew: pick('autoRenew', s.autoRenew),
      priceMinor: paired ? price : s.priceMinor,
      currency: paired ? currency : s.currency,
    );
  }
}
