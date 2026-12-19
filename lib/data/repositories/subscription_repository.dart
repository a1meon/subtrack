import '../../domain/entities/platform_category.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/entities/subscription_draft.dart';
import '../../domain/entities/subscription_view.dart';
import '../../domain/value_objects/local_date.dart';

/// docs/architecture.md §13.
abstract interface class SubscriptionRepository {
  Stream<List<SubscriptionView>>
  watchHome(); // 已按 nextDueDate 升序，含 alertLevel、platform、account
  Stream<SubscriptionView?> watch(String id);
  Future<Subscription> upsert(SubscriptionDraft draft); // draft 校验在 domain
  Future<void> delete(String id);

  /// Update only the category, including for reader rows with unknown prices.
  Future<void> setCategory(String id, PlatformCategory category);

  /// 续费一期（§3.2），价格未知也可用；返回续费前的到期日，供"撤销"
  Future<LocalDate> renewOnePeriod(String id);

  /// 只改到期日（撤销续费用），并把 nextDueDate 记入 manualFields
  Future<void> setNextDueDate(String id, LocalDate due);
}
