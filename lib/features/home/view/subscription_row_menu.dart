import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../subscriptions/subscription_actions.dart';

enum _RowAction { renew, edit, copy, delete }

/// Context menu for a subscription row (docs/design/02 §2): 续费一期 /
/// 编辑 / 复制金额 / 删除. Opens at [position] (right click) or under the
/// pointer's row on long press.
Future<void> showSubscriptionRowMenu(
  BuildContext context,
  WidgetRef ref,
  SubscriptionView view, {
  required VoidCallback onEdit,
  Offset? position,
}) async {
  final t = context.tokens;
  final box = context.findRenderObject() as RenderBox?;
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
  if (box == null || overlay == null) return;
  final anchor = position ?? box.localToGlobal(box.size.center(Offset.zero));
  final rect = RelativeRect.fromRect(
    Rect.fromLTWH(anchor.dx, anchor.dy, 0, 0),
    Offset.zero & overlay.size,
  );
  PopupMenuItem<_RowAction> item(
    _RowAction a,
    IconData icon,
    String label, {
    Color? color,
  }) => PopupMenuItem(
    value: a,
    height: t.isDesktop ? 30 : 44,
    child: Row(
      children: [
        Icon(icon, size: 16, color: color ?? t.colors.textSecondary),
        SizedBox(width: t.space.s2),
        Text(label, style: t.text.body.copyWith(color: color)),
      ],
    ),
  );
  final action = await showMenu<_RowAction>(
    context: context,
    position: rect,
    items: [
      item(_RowAction.renew, Icons.event_repeat_rounded, '续费一期'),
      item(_RowAction.edit, Icons.edit_outlined, '编辑'),
      item(_RowAction.copy, Icons.content_copy_rounded, '复制金额'),
      const PopupMenuDivider(),
      item(
        _RowAction.delete,
        Icons.delete_outline_rounded,
        '删除',
        color: t.colors.dangerFg,
      ),
    ],
  );
  if (!context.mounted || action == null) return;
  switch (action) {
    case _RowAction.renew:
      await renewOnePeriod(context, ref, view);
    case _RowAction.edit:
      onEdit();
    case _RowAction.copy:
      await copyAmount(context, view);
    case _RowAction.delete:
      await confirmAndDeleteSubscription(context, ref, view);
  }
}
