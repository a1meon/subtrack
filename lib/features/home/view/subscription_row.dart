import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/data_source.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/value_objects/alert_level.dart';
import '../../../domain/value_objects/cycle_unit.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../shared/format.dart';
import '../../../shared/subscription_price.dart';
import '../../../shared/widgets/alert_style.dart';
import '../../../shared/widgets/days_badge.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../subscriptions/subscription_actions.dart';
import 'subscription_row_menu.dart';

/// Subscription list row (docs/design/02 §2).
///
/// Phone: tap opens the platform detail; swipe left renews one period,
/// swipe right deletes (with confirmation). Mac: click selects, double
/// click edits, right click opens the context menu. Every action is also
/// exposed as a screen-reader custom action.
class SubscriptionRow extends ConsumerWidget {
  const SubscriptionRow({
    super.key,
    required this.view,
    required this.onOpen,
    required this.onEdit,
    this.selected = false,
    this.swipeable = true,
  });

  final SubscriptionView view;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final bool selected;
  final bool swipeable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final today = ref.watch(clockProvider).today();
    final s = view.subscription;
    final alert = AlertStyle.of(view.alertLevel, t.colors);
    final badgeText = view.alertLevel == AlertLevel.muted
        ? '已暂停'
        : formatBadgeDays(view.daysLeft, s.nextDueDate, today);
    final monthly = monthlyCost(view);
    final showMonthly =
        monthly != null &&
        !(s.cycle.unit == CycleUnit.month && s.cycle.count == 1);
    final large = MediaQuery.textScalerOf(context).scale(10) >= 13;

    final title = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: view.platformName),
          TextSpan(
            text: ' · ${_label(view.accountLabel)}',
            style: TextStyle(color: t.colors.textSecondary),
          ),
        ],
      ),
      style: t.text.headline,
      maxLines: large ? 2 : 1,
      overflow: TextOverflow.ellipsis,
    );
    final subtitle = Row(
      children: [
        Flexible(
          child: Text(
            [
              if (s.planName.isNotEmpty) s.planName,
              formatCycle(s.cycle),
              formatMonthDay(s.nextDueDate, today: today),
            ].join(' · '),
            style: t.text.subhead.copyWith(color: t.colors.textSecondary),
            maxLines: large ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SizedBox(width: t.space.s1),
        _SourceMark(view: view),
      ],
    );
    final amount = Column(
      crossAxisAlignment: large
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          priceLabel(s),
          style: s.price == null
              ? t.text.subhead.copyWith(color: t.colors.textTertiary)
              : t.text.headline.tabular,
        ),
        if (showMonthly)
          Text(
            '≈ ${formatMoney(monthly, wholeUnits: true)}/月',
            style: t.text.footnote.tabular.copyWith(
              color: t.colors.textTertiary,
            ),
          ),
      ],
    );
    final badge = DaysBadge(level: view.alertLevel, label: badgeText);

    final body = LayoutBuilder(
      builder: (context, constraints) {
        final compact = !t.isDesktop && constraints.maxWidth < 420;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            t.space.s4 - 3,
            t.isDesktop ? t.space.s2 : t.space.s3,
            t.space.s4,
            t.isDesktop ? t.space.s2 : t.space.s3,
          ),
          child: Row(
            crossAxisAlignment: large
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              PlatformAvatar(
                platform: view.platform,
                size: t.isDesktop ? 30 : 40,
              ),
              SizedBox(width: t.space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    title,
                    const SizedBox(height: 2),
                    subtitle,
                    if (large) ...[
                      SizedBox(height: t.space.s2),
                      Wrap(
                        spacing: t.space.s3,
                        runSpacing: t.space.s1,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [amount, badge],
                      ),
                    ],
                  ],
                ),
              ),
              if (!large && compact) ...[
                SizedBox(width: t.space.s2),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    amount,
                    SizedBox(height: t.space.s1),
                    badge,
                  ],
                ),
              ] else if (!large) ...[
                SizedBox(width: t.space.s3),
                amount,
                SizedBox(width: t.space.s3),
                badge,
              ],
            ],
          ),
        );
      },
    );

    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.isDesktop ? 56 : 68),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? t.colors.accentSoft : null,
          border: Border(
            left: BorderSide(
              color: showsAlertBar(view.alertLevel)
                  ? alert.solid
                  : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: body,
      ),
    );

    Widget interactive = InkWell(
      onTap: onOpen,
      onDoubleTap: t.isDesktop ? onEdit : null,
      onLongPress: t.isDesktop
          ? null
          : () => showSubscriptionRowMenu(context, ref, view, onEdit: onEdit),
      onSecondaryTapDown: (d) => showSubscriptionRowMenu(
        context,
        ref,
        view,
        onEdit: onEdit,
        position: d.globalPosition,
      ),
      child: row,
    );

    if (swipeable && !t.isDesktop) {
      interactive = _Swipe(view: view, child: interactive);
    }

    return Semantics(
      label: _spoken(view, today, badgeText, alert.spoken),
      selected: selected,
      button: true,
      excludeSemantics: true,
      customSemanticsActions: {
        const CustomSemanticsAction(label: '续费一期'): () =>
            renewOnePeriod(context, ref, view),
        const CustomSemanticsAction(label: '编辑'): onEdit,
        const CustomSemanticsAction(label: '删除'): () =>
            confirmAndDeleteSubscription(context, ref, view),
      },
      onTap: onOpen,
      child: interactive,
    );
  }

  /// Account notes keep their first 8 characters before ellipsis (02 §2).
  static String _label(String label) {
    final chars = label.characters;
    return chars.length > 8 ? '${chars.take(8)}…' : label;
  }

  static String _spoken(
    SubscriptionView v,
    LocalDate today,
    String badge,
    String level,
  ) {
    final s = v.subscription;
    final due = v.alertLevel == AlertLevel.muted
        ? '已暂停'
        : formatDaysLeft(v.daysLeft);
    return [
      v.platformName,
      '账号 ${v.accountLabel}',
      if (s.planName.isNotEmpty) '${s.planName} 套餐',
      '${formatCycle(s.cycle)} ${spokenPrice(s)}',
      due,
      level,
    ].join('，');
  }
}

/// Small data-source mark after the subtitle: link / mail / pencil.
class _SourceMark extends ConsumerWidget {
  const _SourceMark({required this.view});

  final SubscriptionView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final (icon, tip) = switch (view.subscription.source) {
      DataSource.webReader => (Icons.link_rounded, 'App 内读取'),
      DataSource.subUrl => (Icons.vpn_lock_rounded, '订阅链接直读'),
      DataSource.apiKey => (Icons.key_rounded, 'API 余额直读'),
      DataSource.email => (Icons.mail_outline_rounded, '邮件解析'),
      DataSource.manual => (Icons.edit_outlined, '手动记录'),
    };
    final lastRead = view.account.lastReadAt;
    final message = lastRead == null
        ? tip
        : '$tip · 上次读取：${formatTimestamp(lastRead, ref.watch(clockProvider).today())}';
    return Tooltip(
      message: message,
      child: Icon(icon, size: 12, color: t.colors.textTertiary),
    );
  }
}

/// Phone swipe actions: left = 续费 (accent), right = 删除 (red).
class _Swipe extends ConsumerWidget {
  const _Swipe({required this.view, required this.child});

  final SubscriptionView view;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    Widget bg(Color color, IconData icon, String label, Alignment align) =>
        Container(
          color: color,
          alignment: align,
          padding: EdgeInsets.symmetric(horizontal: t.space.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: t.colors.textOnAccent, size: 20),
              Text(
                label,
                style: t.text.caption.copyWith(color: t.colors.textOnAccent),
              ),
            ],
          ),
        );
    return Dismissible(
      key: ValueKey('swipe-${view.subscription.id}'),
      background: bg(
        t.colors.dangerSolid,
        Icons.delete_outline_rounded,
        '删除',
        Alignment.centerLeft,
      ),
      secondaryBackground: bg(
        t.colors.accent,
        Icons.event_repeat_rounded,
        '续费',
        Alignment.centerRight,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          await renewOnePeriod(context, ref, view);
        } else {
          await confirmAndDeleteSubscription(context, ref, view);
        }
        // The list updates from the repository stream; never let the
        // Dismissible remove the row itself.
        return false;
      },
      child: child,
    );
  }
}
