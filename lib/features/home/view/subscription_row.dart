import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/data_source.dart';
import '../../../domain/entities/quota_unit.dart';
import '../../../domain/entities/subscription_status.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/value_objects/alert_level.dart';
import '../../../domain/value_objects/cycle_unit.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../domain/value_objects/money.dart';
import '../../../shared/format.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/subscription_price.dart';
import '../../../shared/widgets/alert_style.dart';
import '../../../shared/widgets/days_badge.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/spring_expander.dart';
import '../../../shared/widgets/swipe_renew_container.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../../shared/widgets/vpn_quota_meter.dart';
import '../../subscriptions/subscription_actions.dart';
import '../home_category_filter.dart';
import 'subscription_row_menu.dart';

/// Minimalist V2 subscription row.
///
/// - No `3px` left alert bar and no coloured badge capsules.
/// - Monochrome [PlatformAvatar] (`32px` desktop / `36px` mobile).
/// - Quiet [DaysBadge]: `> 3 天` plain `text.tertiary`, `<= 3 天` / overdue
///   `6px` `dangerDot` + `dangerFg`, `已暂停` dims row content to `0.55`,
///   `noExpiry` shows quiet `不限时`.
/// - Supports V2 `2px` VPN traffic meter, DeepSeek/API balance & credits,
///   and `isBundled` / `bundledWith` subtle monochrome perk marker.
class SubscriptionRow extends ConsumerStatefulWidget {
  const SubscriptionRow({
    super.key,
    required this.view,
    required this.onOpen,
    required this.onEdit,
    this.selected = false,
    this.expanded = false,
    this.onToggleExpand,
    this.swipeable = true,
  });

  final SubscriptionView view;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final bool selected;
  final bool expanded;
  final VoidCallback? onToggleExpand;
  final bool swipeable;

  @override
  ConsumerState<SubscriptionRow> createState() => _SubscriptionRowState();
}

class _SubscriptionRowState extends ConsumerState<SubscriptionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final view = widget.view;
    final today = ref.watch(clockProvider).today();
    final s = view.subscription;
    final alert = AlertStyle.of(view.alertLevel, c);
    final isNoExpiry = s.noExpiry;
    final muted =
        s.status == SubscriptionStatus.paused ||
        (!isNoExpiry && view.alertLevel == AlertLevel.muted);
    final badgeText = muted
        ? '已暂停'
        : isNoExpiry
        ? '不限时'
        : formatDaysLeftShort(view.daysLeft);
    final badgeLevel = isNoExpiry && !muted ? AlertLevel.ok : view.alertLevel;
    final badgeDaysLeft = isNoExpiry ? null : view.daysLeft;

    final monthly = monthlyCost(view);
    final showMonthly =
        monthly != null &&
        !s.isBundled &&
        !isNoExpiry &&
        !(s.cycle.unit == CycleUnit.month && s.cycle.count == 1);
    final large = MediaQuery.textScalerOf(context).scale(10) >= 13;
    final reduced = AppMotionV2.isReduced(context);
    final canInlineExpand = !t.isDesktop && widget.onToggleExpand != null;

    final hasVpnMeter =
        s.quotaUnit == QuotaUnit.bytes &&
        s.quotaTotal != null &&
        s.quotaTotal! > 0;
    final quotaText = !hasVpnMeter ? formatQuotaSummary(s) : null;
    final bundledNote = s.isBundled
        ? (s.bundledWith != null && s.bundledWith!.trim().isNotEmpty
              ? '随 ${s.bundledWith!.trim()} 附赠'
              : '联合权益附赠')
        : null;

    final title = Row(
      children: [
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: view.platformName),
                TextSpan(
                  text: ' · ${_label(view.accountLabel)}',
                  style: TextStyle(
                    color: c.textTertiary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
            style: t.text.headline.copyWith(fontWeight: FontWeight.w500),
            maxLines: large ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (s.isBundled) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: c.bgSubtle,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: c.borderHairline),
            ),
            child: Text(
              '附赠',
              style: t.text.caption.copyWith(
                fontSize: 10,
                color: c.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );

    final subtitleParts = <String>[
      if (s.planName.isNotEmpty) s.planName,
      if (bundledNote != null)
        bundledNote
      else if (isNoExpiry)
        '不限时'
      else ...[
        formatCycle(s.cycle),
        formatMonthDay(s.nextDueDate, today: today),
      ],
    ];

    final subtitle = Row(
      children: [
        Flexible(
          child: Text(
            subtitleParts.join(' · '),
            style: t.text.subhead.copyWith(color: c.textSecondary),
            maxLines: large ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SizedBox(width: t.space.s1),
        _SourceMark(view: view),
      ],
    );

    final priceDisplay =
        s.isBundled && (s.priceMinor == null || s.priceMinor == 0)
        ? '附赠'
        : priceLabel(s);
    final priceText = Text(
      priceDisplay,
      style: (s.price == null || s.isBundled)
          ? t.text.subhead.copyWith(color: c.textTertiary)
          : t.text.headline.tabular.copyWith(fontWeight: FontWeight.w500),
      maxLines: 1,
    );

    final badge = DaysBadge(
      level: badgeLevel,
      label: badgeText,
      daysLeft: badgeDaysLeft,
    );

    final trailingDesktopOrCompact = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [priceText, const SizedBox(height: 3), badge],
    );

    final showHoverActions = t.isDesktop && _hovered;

    final trailingBlock = Stack(
      alignment: Alignment.centerRight,
      children: [
        AnimatedOpacity(
          opacity: showHoverActions ? 0.08 : 1.0,
          duration: reduced ? AppMotionV2.reduced : AppMotionV2.hover,
          curve: AppMotionV2.standard,
          child: trailingDesktopOrCompact,
        ),
        if (t.isDesktop)
          IgnorePointer(
            ignoring: !showHoverActions,
            child: AnimatedOpacity(
              opacity: showHoverActions ? 1.0 : 0.0,
              duration: reduced
                  ? AppMotionV2.reduced
                  : const Duration(milliseconds: 160),
              curve: AppMotionV2.decel,
              child: AnimatedSlide(
                offset: showHoverActions || reduced
                    ? Offset.zero
                    : const Offset(0.08, 0),
                duration: reduced
                    ? AppMotionV2.reduced
                    : const Duration(milliseconds: 160),
                curve: AppMotionV2.decel,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isNoExpiry) ...[
                      _DesktopHoverChip(
                        label: '续费',
                        tooltip: '续费一期',
                        onTap: () => renewOnePeriod(context, ref, view),
                      ),
                      const SizedBox(width: 4),
                    ],
                    _DesktopHoverChip(
                      label: '编辑',
                      tooltip: '编辑订阅',
                      onTap: widget.onEdit,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    final rowContent = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: t.space.s4,
        vertical: t.isDesktop ? t.space.s2 + 2 : t.space.s3,
      ),
      child: Row(
        crossAxisAlignment: large
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          PlatformAvatar(platform: view.platform, size: t.isDesktop ? 32 : 36),
          SizedBox(width: t.space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                title,
                const SizedBox(height: 2),
                subtitle,
                if (hasVpnMeter) ...[
                  const SizedBox(height: 6),
                  VpnQuotaMeter(
                    quotaUsed: s.quotaUsed,
                    quotaTotal: s.quotaTotal!,
                  ),
                ] else if (quotaText != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    quotaText,
                    style: t.text.caption.tabular.copyWith(
                      fontSize: 11.5,
                      color: c.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (large) ...[
                  SizedBox(height: t.space.s2),
                  Wrap(
                    spacing: t.space.s3,
                    runSpacing: t.space.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [priceText, badge],
                  ),
                ],
              ],
            ),
          ),
          if (!large) ...[SizedBox(width: t.space.s3), trailingBlock],
          if (canInlineExpand) ...[
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: widget.expanded ? 0.5 : 0.0,
              duration: reduced
                  ? AppMotionV2.reduced
                  : const Duration(milliseconds: 240),
              curve: AppMotionV2.decel,
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: c.textTertiary,
              ),
            ),
          ],
        ],
      ),
    );

    final bgColor = widget.selected
        ? c.bgSelected
        : (_hovered && t.isDesktop ? c.bgHover : Colors.transparent);

    final mainTap = canInlineExpand ? widget.onToggleExpand! : widget.onOpen;

    Widget rowHeader = MouseRegion(
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: reduced ? AppMotionV2.reduced : AppMotionV2.hover,
        curve: AppMotionV2.standard,
        constraints: BoxConstraints(minHeight: t.isDesktop ? 58 : 68),
        color: bgColor,
        child: InkWell(
          onTap: mainTap,
          onDoubleTap: t.isDesktop ? widget.onEdit : null,
          onLongPress: t.isDesktop
              ? null
              : () => showSubscriptionRowMenu(
                  context,
                  ref,
                  view,
                  onEdit: widget.onEdit,
                ),
          onSecondaryTapDown: (d) => showSubscriptionRowMenu(
            context,
            ref,
            view,
            onEdit: widget.onEdit,
            position: d.globalPosition,
          ),
          hoverColor: Colors.transparent,
          child: Opacity(opacity: muted ? 0.55 : 1.0, child: rowContent),
        ),
      ),
    );

    if (widget.swipeable && !t.isDesktop && !isNoExpiry) {
      rowHeader = SwipeRenewContainer(
        onRenew: () => renewOnePeriod(context, ref, view),
        onDelete: () => confirmAndDeleteSubscription(context, ref, view),
        child: rowHeader,
      );
    }

    final semanticHeader = Semantics(
      label: _spoken(view, today, badgeText, alert.spoken),
      selected: widget.selected,
      expanded: canInlineExpand ? widget.expanded : null,
      button: true,
      excludeSemantics: true,
      customSemanticsActions: {
        if (!isNoExpiry)
          const CustomSemanticsAction(label: '续费一期'): () =>
              renewOnePeriod(context, ref, view),
        const CustomSemanticsAction(label: '编辑'): widget.onEdit,
        const CustomSemanticsAction(label: '删除'): () =>
            confirmAndDeleteSubscription(context, ref, view),
      },
      onTap: mainTap,
      child: rowHeader,
    );

    if (!canInlineExpand) return semanticHeader;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        semanticHeader,
        SpringExpander(
          expanded: widget.expanded,
          child: _ExpandedDrawer(
            view: view,
            monthly: showMonthly ? monthly : null,
            onRenew: isNoExpiry
                ? null
                : () => renewOnePeriod(context, ref, view),
            onEdit: widget.onEdit,
            onManagePlatform: widget.onOpen,
          ),
        ),
      ],
    );
  }

  /// Account notes keep their first 8 characters before ellipsis.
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
        : s.noExpiry
        ? '不限时'
        : formatDaysLeft(v.daysLeft);
    final quota = formatQuotaSummary(s);
    return [
      v.platformName,
      '账号 ${v.accountLabel}',
      if (s.planName.isNotEmpty) '${s.planName} 套餐',
      if (s.isBundled)
        (s.bundledWith != null && s.bundledWith!.trim().isNotEmpty
            ? '随 ${s.bundledWith!.trim()} 附赠'
            : '附赠')
      else
        '${formatCycle(s.cycle)} ${spokenPrice(s)}',
      ?quota,
      due,
      if (!s.noExpiry) level,
    ].join('，');
  }
}

class _ExpandedDrawer extends StatelessWidget {
  const _ExpandedDrawer({
    required this.view,
    required this.monthly,
    required this.onRenew,
    required this.onEdit,
    required this.onManagePlatform,
  });

  final SubscriptionView view;
  final Money? monthly;
  final VoidCallback? onRenew;
  final VoidCallback onEdit;
  final VoidCallback onManagePlatform;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final s = view.subscription;
    final sourceLabel = switch (s.source) {
      DataSource.webReader => 'App 内读取',
      DataSource.subUrl => '订阅链接直读',
      DataSource.apiKey => 'API Key 直读',
      DataSource.email => '邮件解析',
      DataSource.manual => '手动记录',
    };
    final monthlyMoney = monthly;
    final dueDetail = s.noExpiry
        ? '不限时（无固定到期日）'
        : monthlyMoney != null
        ? '${formatFullDate(s.nextDueDate)} · 约 ${formatMoney(monthlyMoney, wholeUnits: true)}/月'
        : formatFullDate(s.nextDueDate);
    final quotaSummary = formatQuotaSummary(s);

    Widget kv(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: t.text.footnote.copyWith(fontSize: 11, color: c.textTertiary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: t.text.footnote.tabular.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: c.textPrimary,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(t.space.s4, 0, t.space.s4, t.space.s3 + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: c.bgSubtle,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.borderHairline),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: kv(
                        '分类',
                        uiCategoryLabelOf(view.platform.category),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: kv('来源', sourceLabel)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: kv(
                        '续费方式',
                        s.noExpiry
                            ? '按量 / 不限时'
                            : (s.autoRenew ? '自动续费' : '手动续费'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: kv('到期详情', dueDetail)),
                  ],
                ),
                if (quotaSummary != null || s.isBundled) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (quotaSummary != null)
                        Expanded(child: kv('余量 / 余额', quotaSummary)),
                      if (quotaSummary != null && s.isBundled)
                        const SizedBox(width: 12),
                      if (s.isBundled)
                        Expanded(
                          child: kv(
                            '权益归属',
                            s.bundledWith != null &&
                                    s.bundledWith!.trim().isNotEmpty
                                ? '随 ${s.bundledWith!.trim()} 附赠'
                                : '联合会员附赠',
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (onRenew != null)
                _DrawerMiniButton(
                  label: '续费一期',
                  icon: Icons.refresh_rounded,
                  solid: true,
                  onTap: onRenew!,
                ),
              _DrawerMiniButton(
                label: '编辑',
                icon: Icons.edit_outlined,
                onTap: onEdit,
              ),
              _DrawerMiniButton(
                label: '管理平台',
                icon: Icons.open_in_new_rounded,
                onTap: onManagePlatform,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DrawerMiniButton extends StatelessWidget {
  const _DrawerMiniButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.solid = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final bg = solid ? c.accent : c.bgSurface;
    final fg = solid ? c.textOnAccent : c.textPrimary;
    return TactileScale(
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: solid ? BorderSide.none : BorderSide(color: c.borderDefault),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: fg),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: t.text.footnote.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopHoverChip extends StatelessWidget {
  const _DesktopHoverChip({
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Tooltip(
      message: tooltip,
      child: TactileScale(
        child: Material(
          color: c.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
            side: BorderSide(color: c.borderDefault),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            hoverColor: c.bgSubtle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                label,
                style: t.text.footnote.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: c.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small data-source mark after the subtitle.
class _SourceMark extends ConsumerWidget {
  const _SourceMark({required this.view});

  final SubscriptionView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final (icon, tip) = switch (view.subscription.source) {
      DataSource.webReader => (Icons.link_rounded, 'App 内读取'),
      DataSource.subUrl => (Icons.rss_feed_rounded, '订阅链接直读'),
      DataSource.apiKey => (Icons.key_rounded, 'API Key 直读'),
      DataSource.email => (Icons.mail_outline_rounded, '邮件解析'),
      DataSource.manual => (Icons.edit_outlined, '手动记录'),
    };
    final lastRead = view.account.lastReadAt;
    final message = lastRead == null
        ? tip
        : '$tip · 上次读取：${formatTimestamp(lastRead, ref.watch(clockProvider).today())}';
    return Tooltip(
      message: message,
      child: Icon(icon, size: 11.5, color: t.colors.textTertiary),
    );
  }
}
