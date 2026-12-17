import '../../domain/entities/field_conflict.dart';
import '../../domain/entities/login_result.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/entities/subscription_snapshot.dart';

/// docs/architecture.md §13.
abstract interface class ReaderService {
  Future<LoginResult> openLogin(String accountId); // 弹出 SessionWebView
  Future<ReadResult> refresh(String accountId);

  /// 返回未自动应用的冲突字段；空列表表示已全部应用
  Future<List<FieldConflict>> applySnapshot(
    String accountId,
    SubscriptionSnapshot s,
  );
  Future<void> resolveConflict(
    String subscriptionId,
    String field, {
    required bool useRead,
  });
}
