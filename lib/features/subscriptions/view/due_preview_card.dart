import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/value_objects/alert_level.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../shared/format.dart';
import '../subscription_form_model.dart';

/// Quiet single-line due-date preview strip (V2.1):
/// `下次到期 1月17日（周日）· 31 天后 · 之后 2月17日、3月17日`.
/// Only `<= 3 天` / overdue renders a `6px dangerDot` + `dangerFg`.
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
    final c = t.colors;
    final urgent =
        preview.daysLeft <= t.layout.dangerDays ||
        preview.level == AlertLevel.danger;
    final following = preview.following
        .map((d) => formatMonthDay(d, today: today))
        .join('、');
    final suggested = preview.suggested;
    final datePart =
        '${formatMonthDay(preview.next, today: today)}（${formatWeekday(preview.next)}）';

    return Semantics(
      liveRegion: true,
      container: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (urgent) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: c.dangerDot,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '下次到期 $datePart · ',
                          style: TextStyle(color: c.textSecondary),
                        ),
                        TextSpan(
                          text: formatDaysLeftShort(preview.daysLeft),
                          style: TextStyle(
                            color: urgent ? c.dangerFg : c.textPrimary,
                            fontWeight: urgent
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                        if (following.isNotEmpty)
                          TextSpan(
                            text: ' · 之后 $following',
                            style: TextStyle(color: c.textTertiary),
                          ),
                      ],
                    ),
                    style: t.text.footnote.tabular.copyWith(fontSize: 12.5),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (suggested != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '日期已过 · 推算下次到期为 ${formatMonthDay(suggested, today: today)}',
                      style: t.text.footnote.copyWith(color: c.textTertiary),
                    ),
                  ),
                  TextButton(
                    onPressed: onUseSuggested,
                    style: TextButton.styleFrom(
                      foregroundColor: c.textPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      '使用推算日期',
                      style: t.text.footnote.copyWith(
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
