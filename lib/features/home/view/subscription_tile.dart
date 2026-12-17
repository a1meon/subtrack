import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/value_objects/alert_level.dart';
import '../../../shared/format.dart';
import '../../../shared/platform_monogram.dart';

/// Minimal subscription row; the real design is docs/design/02 §2 (F2).
class SubscriptionTile extends StatelessWidget {
  const SubscriptionTile({super.key, required this.view});

  final SubscriptionView view;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final s = view.subscription;
    final levelColor = switch (view.alertLevel) {
      AlertLevel.danger => c.dangerFg,
      AlertLevel.warning => c.warningFg,
      AlertLevel.ok => c.okFg,
      AlertLevel.muted => c.textTertiary,
    };
    return ListTile(
      leading: PlatformMonogram(platform: view.platform),
      title: Text('${view.platformName} · ${s.planName}'),
      subtitle: Text(
        '${view.accountLabel} · '
        '${s.price == null ? '价格未知' : formatMoney(s.price!)}',
      ),
      trailing: Text(
        formatDaysLeft(view.daysLeft),
        style: TextStyle(color: levelColor),
      ),
      onTap: () => context.push(Routes.platform(view.platform.id)),
      onLongPress: () => context.push(Routes.editSubscription(s.id)),
    );
  }
}
