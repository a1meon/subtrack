import '../../domain/entities/field_conflict.dart';
import '../../domain/entities/login_spec.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/entities/subscription_snapshot.dart';

/// docs/architecture.md §13.
abstract interface class ReaderService {
  /// 登录页参数：sessionKey、loginUrl、allowedHosts、isLoggedIn(Uri)。
  /// 前端用它渲染 SessionWebView 和自己的顶栏（设计 04 §4），检测到已登录后调 refresh
  Future<LoginSpec> prepareLogin(String accountId);

  /// 清除本机会话（SessionWebView.clear）
  Future<void> logout(String accountId);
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
