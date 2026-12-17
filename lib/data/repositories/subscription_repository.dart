import '../../domain/entities/subscription.dart';
import '../../domain/entities/subscription_draft.dart';
import '../../domain/entities/subscription_view.dart';

/// docs/architecture.md §13.
abstract interface class SubscriptionRepository {
  Stream<List<SubscriptionView>>
  watchHome(); // 已按 nextDueDate 升序，含 alertLevel、platform、account
  Stream<SubscriptionView?> watch(String id);
  Future<Subscription> upsert(SubscriptionDraft draft); // draft 校验在 domain
  Future<void> delete(String id);
}
