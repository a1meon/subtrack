import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/days_badge.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../home_sections.dart';

/// "按平台" row (docs/design/04 §1): icon with account count, name,
/// "2 个账号 · 每月 $40.00", nearest due badge.
class PlatformRollupRow extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final today = ref.watch(clockProvider).today();
    final next = rollup.next;
    final monthly = rollup.monthly.map(formatMoney).join(' + ');
    final subtitle = [
      '${rollup.accountCount} 个账号',
      if (monthly.isNotEmpty) '每月 $monthly',
    ].join(' · ');
    final badgeLabel = next == null
        ? '已暂停'
        : formatBadgeDays(next.daysLeft, next.subscription.nextDueDate, today);
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${rollup.platform.name}，$subtitle'
          '${next == null ? '' : '，最近 ${formatDaysLeft(next.daysLeft)}'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: selected ? t.colors.accentSoft : null,
          constraints: BoxConstraints(minHeight: t.isDesktop ? 52 : 64),
          padding: EdgeInsets.symmetric(
            horizontal: t.space.s4,
            vertical: t.space.s2,
          ),
          child: Row(
            children: [
              PlatformAvatar(
                platform: rollup.platform,
                size: t.isDesktop ? 30 : 40,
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
