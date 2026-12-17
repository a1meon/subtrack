import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../home_sections.dart';

/// Platform share bar + legend for the primary currency (02 §1, 01 §2.3):
/// 6px high, `radius.full`, 2px gaps, chart palette in order of amount,
/// grey for "其他". Legend shows at most 3 entries + "其他".
class ShareBar extends StatelessWidget {
  const ShareBar({super.key, required this.slices});

  final List<ShareSlice> slices;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final palette = t.colors.chart;
    Color colorOf(int i, ShareSlice s) =>
        s.isOther ? t.colors.chartOther : palette[i % palette.length];
    final legend = legendSlices(slices);
    final spoken = legend
        .map((s) => '${s.label} ${(s.fraction * 100).round()}%')
        .join('，');
    return Semantics(
      label: '平台占比：$spoken',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(t.radius.full),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  for (var i = 0; i < slices.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: (slices[i].fraction * 1000).round().clamp(1, 1000),
                      child: ColoredBox(
                        color: colorOf(i, slices[i]),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: t.space.s2),
          Wrap(
            spacing: t.space.s3,
            runSpacing: t.space.s1,
            children: [
              for (var i = 0; i < legend.length; i++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: legend[i].isOther
                            ? t.colors.chartOther
                            : palette[i % palette.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: t.space.s1),
                    Text(
                      '${legend[i].label} ${(legend[i].fraction * 100).round()}%',
                      style: t.text.caption.copyWith(
                        color: t.colors.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
