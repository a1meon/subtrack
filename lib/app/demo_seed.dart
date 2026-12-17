import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/subscription_draft.dart';
import '../domain/entities/subscription_status.dart';
import '../domain/value_objects/billing_cycle.dart';
import '../features/home/home_controller.dart';
import 'di.dart';

/// `--dart-define=DEMO=rich` adds more sample data on top of the in-memory
/// fakes (custom platforms, yearly, CNY, overdue and paused rows), so every
/// home state can be seen and screenshotted. Uses only the §13 interfaces.
const demoMode = String.fromEnvironment('DEMO');

/// `--dart-define=DEMO_SELECT=<subscriptionId>` preselects a row so the
/// Mac detail pane can be screenshotted without clicking.
const demoSelect = String.fromEnvironment('DEMO_SELECT');

Future<void> seedDemoData(ProviderContainer container) async {
  if (demoSelect.isNotEmpty) {
    container.read(selectedSubscriptionProvider.notifier).select(demoSelect);
  }
  if (demoMode != 'rich') return;
  final platforms = container.read(platformRepositoryProvider);
  final accounts = container.read(accountRepositoryProvider);
  final subs = container.read(subscriptionRepositoryProvider);
  final today = container.read(clockProvider).today();

  Future<void> add(
    String platformName,
    String label,
    String plan,
    int price,
    String currency,
    int dueInDays, {
    BillingCycle cycle = BillingCycle.monthly,
    bool autoRenew = true,
    SubscriptionStatus status = SubscriptionStatus.active,
  }) async {
    final p = await platforms.addCustom(name: platformName);
    final a = await accounts.create(platformId: p.id, label: label);
    final due = today.addDays(dueInDays);
    await subs.upsert(
      SubscriptionDraft(
        accountId: a.id,
        planName: plan,
        priceMinor: price,
        currency: currency,
        cycle: cycle,
        anchorDate: due,
        nextDueDate: due,
        autoRenew: autoRenew,
        status: status,
      ),
    );
  }

  await add(
    'Midjourney',
    '个人',
    'Standard',
    28800,
    'USD',
    75,
    cycle: BillingCycle.yearly,
  );
  await add(
    '网易云音乐',
    '主账号',
    '黑胶 VIP',
    15800,
    'CNY',
    142,
    cycle: BillingCycle.yearly,
  );
  await add('Notion', '团队', 'Plus', 1000, 'USD', -2, autoRenew: false);
  await add(
    '爱奇艺',
    '家庭',
    '黄金会员',
    2500,
    'CNY',
    20,
    status: SubscriptionStatus.paused,
  );
}
