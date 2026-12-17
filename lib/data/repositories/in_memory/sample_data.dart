import 'package:uuid/uuid.dart';

import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/platform_category.dart';
import '../../../domain/entities/subscription.dart';
import '../../../domain/entities/subscription_status.dart';
import '../../../domain/value_objects/billing_cycle.dart';
import '../../../domain/value_objects/local_date.dart';
import 'in_memory_store.dart';

/// Demo data relative to [today]: ChatGPT (two accounts), Claude, RunningHub.
class SampleData {
  SampleData(this.today);

  final LocalDate today;

  late final List<Platform> platforms = const [
    Platform(
      id: 'chatgpt',
      name: 'ChatGPT',
      monogram: 'G',
      colorLight: '#10A37F',
      colorDark: '#0E8F70',
      homepageUrl: 'https://chatgpt.com',
      category: PlatformCategory.ai,
      supportsWebReader: true,
    ),
    Platform(
      id: 'claude',
      name: 'Claude',
      monogram: 'C',
      colorLight: '#D97757',
      colorDark: '#C4694B',
      homepageUrl: 'https://claude.ai',
      category: PlatformCategory.ai,
      supportsWebReader: true,
    ),
    Platform(
      id: 'runninghub',
      name: 'RunningHub',
      monogram: 'RH',
      colorLight: '#2563EB',
      colorDark: '#3B6FE0',
      homepageUrl: 'https://www.runninghub.cn',
      category: PlatformCategory.ai,
      supportsWebReader: true,
    ),
  ];

  late final List<Account> accounts = [
    _account('acc-chatgpt-work', 'chatgpt', '工作号'),
    _account('acc-chatgpt-personal', 'chatgpt', '个人号'),
    _account('acc-claude', 'claude', '个人'),
    _account('acc-runninghub', 'runninghub', '主账号'),
  ];

  late final List<Subscription> subscriptions = [
    _sub('sub-1', 'acc-chatgpt-work', 'Pro', 20000, 'USD', 12),
    _sub('sub-2', 'acc-chatgpt-personal', 'Plus', 2000, 'USD', 2),
    _sub('sub-3', 'acc-claude', 'Pro', 2000, 'USD', 5),
    _sub(
      'sub-4',
      'acc-runninghub',
      '年度会员',
      39900,
      'CNY',
      40,
      cycle: BillingCycle.yearly,
    ),
  ];

  Account _account(String id, String platformId, String label) => Account(
    id: id,
    userId: InMemoryStore.localUserId,
    platformId: platformId,
    label: label,
    sessionKey: const Uuid().v4(),
  );

  Subscription _sub(
    String id,
    String accountId,
    String plan,
    int priceMinor,
    String currency,
    int dueInDays, {
    BillingCycle cycle = BillingCycle.monthly,
    SubscriptionStatus status = SubscriptionStatus.active,
  }) {
    final due = today.addDays(dueInDays);
    return Subscription(
      id: id,
      userId: InMemoryStore.localUserId,
      accountId: accountId,
      planName: plan,
      priceMinor: priceMinor,
      currency: currency,
      cycle: cycle,
      anchorDate: due,
      nextDueDate: due,
      status: status,
      updatedAt: DateTime.now(),
    );
  }
}
