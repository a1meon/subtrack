import '../domain/entities/subscription_view.dart';
import '../shared/format.dart';
import 'planned_notification.dart';
import 'reminder_item.dart';

/// Title and body of a notification (docs/design/04 §5 "通知文案").
typedef NotificationText = ({String title, String body});

/// Builds the text of [n]; [views] supplies platform/account names and
/// prices by subscription id. Subscriptions missing from [views] are left
/// out of the names (the plan was made from the same data, so this only
/// happens in a race with a delete).
NotificationText notificationText(
  PlannedNotification n,
  Map<String, SubscriptionView> views,
) {
  final items = [
    for (final i in n.items)
      if (views[i.subscriptionId] != null) i,
  ];
  if (items.length == 1) {
    return _single(items.single, views[items.single.subscriptionId]!);
  }
  final count = n.items.length;
  final totals = n.reminder.totals.map(formatMoney).join(' + ');
  final names = [for (final i in items) _name(views[i.subscriptionId]!)]
      .join('、');
  final when = _mergedWhen(n.items);
  return (
    title: '$when有 $count 个订阅即将到期',
    body: totals.isEmpty ? names : '共 $totals：$names',
  );
}

NotificationText _single(ReminderItem item, SubscriptionView v) {
  final s = v.subscription;
  final days = item.offsetDays;
  final renews = s.autoRenew;
  final verb = renews ? '续费' : '到期';
  final when = switch (days) {
    0 => '今天到期',
    1 => '明天$verb',
    _ => '$days 天后$verb',
  };
  final title = '${_name(v)} $when';
  if (!renews) {
    return (title: title, body: '这个订阅没有开自动续费，如需继续请手动续费。');
  }
  final plan = s.planName.isEmpty ? '' : '${s.planName} 套餐';
  final price = s.price == null ? '' : ' ${formatMoney(s.price!)}';
  final head = '$plan$price'.trim();
  final tail = switch (days) {
    0 => '',
    1 => '记得确认是否继续。',
    _ => '${item.dueDate.month}月${item.dueDate.day}日扣费。',
  };
  final body = head.isEmpty
      ? (tail.isEmpty ? '今天扣费。' : tail)
      : (tail.isEmpty ? '$head。' : '$head，$tail');
  return (title: title, body: body);
}

String _name(SubscriptionView v) => '${v.platformName} · ${v.accountLabel}';

/// "今天" when every merged item is due today, "明天" when all tomorrow,
/// otherwise nothing ("有 3 个订阅即将到期").
String _mergedWhen(List<ReminderItem> items) {
  final offsets = items.map((i) => i.offsetDays).toSet();
  if (offsets.length != 1) return '';
  return switch (offsets.single) {
    0 => '今天',
    1 => '明天',
    final d => '$d 天后',
  };
}
