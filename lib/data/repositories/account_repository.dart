import '../../domain/entities/account.dart';

/// docs/architecture.md §13.
abstract interface class AccountRepository {
  Stream<List<Account>> watchByPlatform(String platformId);
  Future<Account> create({
    required String platformId,
    required String label,
    String? note,
  });
  Future<void> update(Account account); // 只改 label/note
  Future<void> delete(String accountId); // 同时清本机会话
}
