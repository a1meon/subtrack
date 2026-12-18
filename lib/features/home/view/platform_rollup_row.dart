import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/days_badge.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../home_sections.dart';

/// "按平台" row: monochrome icon with account count, name,
/// "2 个账号 · 每月 $40.00", quiet/urgent due badge.
class PlatformRollupRow extends StatelessWidget {
  const PlatformRollupRow({
    super.key,
    required this.rollup,
    required this.onTap,
    this.selected = false,
  });

  final PlatformRollup rollup;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final next = rollup.next;
    final monthly = rollup.monthly.map(formatMoney).join(' + ');
    final subtitle = [
      '${rollup.accountCount} 个账号',
      if (monthly.isNotEmpty) '每月 $monthly',
    ].join(' · ');
    final noExpiry = next != null && next.subscription.noExpiry;
    final badgeLabel = next == null
        ? '已暂停'
        : noExpiry
        ? '不限时'
        : formatDaysLeftShort(next.daysLeft);
    final spokenNext = next == null
        ? ''
        : noExpiry
        ? '，不限时'
        : '，最近 ${formatDaysLeft(next.daysLeft)}';
    return Semantics(
      button: true,
      selected: selected,
      label: '${rollup.platform.name}，$subtitle$spokenNext',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: t.colors.bgHover,
        child: Container(
          decoration: BoxDecoration(
            color: selected ? t.colors.bgSelected : null,
            borderRadius: BorderRadius.circular(10),
          ),
          constraints: BoxConstraints(minHeight: t.isDesktop ? 56 : 64),
          padding: EdgeInsets.symmetric(
            horizontal: t.isDesktop ? t.space.s2 : 0,
            vertical: t.space.s2,
          ),
          child: Row(
            children: [
              PlatformAvatar(
                platform: rollup.platform,
                size: t.isDesktop ? 32 : 36,
                count: rollup.accountCount,
              ),
              SizedBox(width: t.space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rollup.platform.name, style: t.text.headline),
                    Text(
                      subtitle,
                      style: t.text.subhead.tabular.copyWith(
                        color: t.colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              DaysBadge(
                level: next?.alertLevel ?? rollup.views.first.alertLevel,
                label: badgeLabel,
                daysLeft: noExpiry ? null : next?.daysLeft,
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: t.colors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
