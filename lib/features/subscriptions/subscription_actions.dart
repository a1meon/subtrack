import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di.dart';
import '../../domain/entities/subscription_view.dart';
import '../../domain/services/due_date.dart';
import '../../domain/value_objects/local_date.dart';
import '../../shared/format.dart';
import '../../shared/subscription_price.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/toast.dart';

/// "续费一期" (§3.2): pushes `nextDueDate` one period and records it in
/// `manualFields`; works for unknown prices too. Shows a toast with「撤销」
/// for 5 seconds.
Future<void> renewOnePeriod(
  BuildContext context,
  WidgetRef ref,
  SubscriptionView view,
) async {
  final s = view.subscription;
  final repo = ref.read(subscriptionRepositoryProvider);
  final LocalDate previous;
  try {
    previous = await repo.renewOnePeriod(s.id);
  } on Object catch (_) {
    if (context.mounted) showToast(context, '续费失败，请重试');
    return;
  }
  if (!context.mounted) return;
  final today = ref.read(clockProvider).today();
  final next = advanceOnePeriod(s.anchorDate, s.cycle, previous);
  showToast(
    context,
    '已续费一期 · 下次到期 ${formatMonthDay(next, today: today)}',
    actionLabel: '撤销',
    onAction: () => repo.setNextDueDate(s.id, previous),
  );
}

/// Asks for confirmation, then deletes. Returns true when deleted.
Future<bool> confirmAndDeleteSubscription(
  BuildContext context,
  WidgetRef ref,
  SubscriptionView view,
) async {
  // Read before the dialog: a confirmed delete runs even if the row is gone.
  final repo = ref.read(subscriptionRepositoryProvider);
  final ok = await showConfirmDialog(
    context,
    title: '删除 ${view.platformName} · ${view.accountLabel} 的订阅？',
    message: '到期提醒也会取消。',
    confirmLabel: '删除',
    destructive: true,
  );
  if (!ok) return false;
  try {
    await repo.delete(view.subscription.id);
  } on Object catch (_) {
    if (context.mounted) showToast(context, '删除失败，请重试');
    return false;
  }
  if (context.mounted) showToast(context, '已删除');
  return true;
}

/// Copies the amount ("20.00") to the clipboard (Mac context menu).
Future<void> copyAmount(BuildContext context, SubscriptionView view) async {
  final price = view.subscription.price;
  if (price == null) {
    showToast(context, unknownPriceLabel);
    return;
  }
  await Clipboard.setData(ClipboardData(text: formatAmount(price)));
  if (context.mounted) showToast(context, '已复制 ${formatMoney(price)}');
}
