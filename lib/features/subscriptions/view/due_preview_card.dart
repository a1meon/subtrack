import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/value_objects/alert_level.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/alert_style.dart';
import '../../../shared/widgets/app_button.dart';
import '../subscription_form_model.dart';

/// "下次到期：2027年1月17日（周日）· 31 天后 / 之后：2月17日、3月17日"
/// in the alert colour it will have on the home list (docs/design/04 §3).
class DuePreviewCard extends StatelessWidget {
  const DuePreviewCard({
    super.key,
    required this.preview,
    required this.today,
    required this.onUseSuggested,
  });

  final DuePreview preview;
  final LocalDate today;
  final VoidCallback onUseSuggested;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = AlertStyle.of(preview.level, t.colors);
    final levelText = switch (preview.level) {
      AlertLevel.danger => '将显示为红色预警',
      AlertLevel.warning => '将显示为黄色预警',
      AlertLevel.ok => '将显示为正常（绿色）',
      AlertLevel.muted => '已暂停，显示为灰色',
    };
    final following = preview.following
        .map((d) => formatMonthDay(d, today: today))
        .join('、');
    final suggested = preview.suggested;
    final fg = preview.level == AlertLevel.ok ? t.colors.okFg : style.fg;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: t.space.s3 + 2,
          vertical: t.space.s3,
        ),
        decoration: BoxDecoration(
          color: style.bg,
          borderRadius: BorderRadius.circular(t.radius.sm + 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(style.icon, size: 16, color: fg),
                ),
                SizedBox(width: t.space.s2),
                Expanded(
                  child: Text(
                    '下次到期：${formatFullDate(preview.next)} · '
                    '${formatDaysLeftShort(preview.daysLeft)}',
                    style: t.text.headline.tabular.copyWith(color: fg),
                  ),
                ),
              ],
            ),
            SizedBox(height: t.space.s1),
            Text(
              '之后：$following · $levelText',
              style: t.text.footnote.copyWith(color: t.colors.textSecondary),
            ),
            if (suggested != null) ...[
              SizedBox(height: t.space.s2),
              Text(
                '这个日期已过，按周期推算下次到期为 '
                '${formatMonthDay(suggested, today: today)}',
                style: t.text.subhead,
              ),
              SizedBox(height: t.space.s2),
              AppButton(
                label: '使用推算日期',
                variant: AppButtonVariant.tinted,
                onPressed: onUseSuggested,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
