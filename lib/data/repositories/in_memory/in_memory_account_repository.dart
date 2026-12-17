import '../../../domain/entities/account.dart';
import '../account_repository.dart';
import 'in_memory_store.dart';

/// Fake [AccountRepository] for front-end development.
class InMemoryAccountRepository implements AccountRepository {
  InMemoryAccountRepository(this._store);

  final InMemoryStore _store;

  @override
  Stream<List<Account>> watchByPlatform(String platformId) => _store.watch(
    () => _store.accounts.where((a) => a.platformId == platformId).toList(),
  );

  @override
  Future<Account> create({
    required String platformId,
    required String label,
    String? note,
  }) async {
    final duplicate = _store.accounts.any(
      (a) => a.platformId == platformId && a.label == label,
    );
    if (duplicate) {
      throw ArgumentError.value(label, 'label', 'already used on $platformId');
    }
    final account = Account(
      id: _store.uuid.v4(),
      platformId: platformId,
      label: label,
      note: note,
      sessionKey: _store.uuid.v4(),
      localUpdatedAt: _store.clock.now(),
    );
    _store.accounts.add(account);
    _store.notify();
    return account;
  }

  @override
  Future<void> update(Account account) async {
    final i = _store.accounts.indexWhere((a) => a.id == account.id);
    if (i < 0) return;
    _store.accounts[i] = _store.accounts[i].copyWith(
      label: account.label,
      note: account.note,
      localUpdatedAt: _store.clock.now(),
    );
    _store.notify();
  }

  @override
  Future<void> delete(String accountId) async {
    // The real implementation also clears the WebView session (§7).
    _store.accounts.removeWhere((a) => a.id == accountId);
    _store.subscriptions.removeWhere((s) => s.accountId == accountId);
    _store.notify();
  }
}
