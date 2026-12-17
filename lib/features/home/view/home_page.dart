import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/format.dart';
import '../home_controller.dart';
import 'subscription_tile.dart';

/// Home: subscriptions sorted by due date (placeholder for task F2).
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptions = ref.watch(homeSubscriptionsProvider);
    final totals = ref.watch(homeMonthlyTotalsProvider).value ?? const [];
    final t = context.tokens;
    return Scaffold(
      appBar: AppBar(
        title: const Text('订阅'),
        actions: [
          IconButton(
            tooltip: '设置',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: '添加订阅',
        onPressed: () => context.push(Routes.subscriptionNew),
        child: const Icon(Icons.add),
      ),
      body: switch (subscriptions) {
        AsyncData(:final value) => ListView(
          padding: EdgeInsets.all(t.space.s4),
          children: [
            Text(
              '每月 ${totals.map((m) => formatMoney(m.total)).join(' · ')}',
              style: TextStyle(color: t.colors.textSecondary),
            ),
            SizedBox(height: t.space.s3),
            for (final view in value) SubscriptionTile(view: view),
          ],
        ),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
