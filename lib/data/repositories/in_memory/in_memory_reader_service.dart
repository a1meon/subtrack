import '../../../domain/entities/field_conflict.dart';
import '../../../domain/entities/login_result.dart';
import '../../../domain/entities/read_result.dart';
import '../../../domain/entities/subscription_snapshot.dart';
import '../reader_service.dart';

/// Fake [ReaderService]: login is cancelled, reading is unsupported.
class InMemoryReaderService implements ReaderService {
  @override
  Future<LoginResult> openLogin(String accountId) async =>
      LoginResult.cancelled;

  @override
  Future<ReadResult> refresh(String accountId) async =>
      const ReadResult.unsupported();

  @override
  Future<List<FieldConflict>> applySnapshot(
    String accountId,
    SubscriptionSnapshot s,
  ) async => const [];

  @override
  Future<void> resolveConflict(
    String subscriptionId,
    String field, {
    required bool useRead,
  }) async {}
}
