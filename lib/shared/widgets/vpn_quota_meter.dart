import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_motion.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/app_tokens.dart';
import '../quota_format.dart';

/// Minimalist V2 `2px` hairline VPN traffic quota meter.
///
/// - Renders remaining traffic ratio (`remaining / total`).
/// - Semantic thresholds:
///   - `> 20%`: monochrome `vpnFill` + `textTertiary`
///   - `10%–20%`: `warningFg` fill + amber text
///   - `< 10%`: `dangerDot` fill + danger text
/// - Animates fill width `0 -> ratio` over `420ms AppMotionV2.decel` (instant
///   under Reduced Motion).
class VpnQuotaMeter extends StatelessWidget {
  const VpnQuotaMeter({
    super.key,
    required this.quotaUsed,
    required this.quotaTotal,
  });

  final int? quotaUsed;
  final int quotaTotal;

  @override
  Widget build(BuildContext context) {
    if (quotaTotal <= 0) return const SizedBox.shrink();
    final t = context.tokens;
    final c = t.colors;
    final reduced = AppMotionV2.isReduced(context);
    final remaining = remainingQuotaBytes(quotaUsed, quotaTotal);
    final ratio = (remaining / quotaTotal).clamp(0.0, 1.0);
    final label = '余 ${formatBytes(remaining)} / ${formatBytes(quotaTotal)}';

    final (Color fillColor, Color textColor) = ratio < 0.10
        ? (c.dangerDot, c.dangerFg)
        : ratio <= 0.20
        ? (c.warningFg, c.warningFg)
        : (c.vpnFill, c.textTertiary);

    final trackMaxWidth = t.isDesktop ? 136.0 : 160.0;

    return Semantics(
      label: '流量$label',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: trackMaxWidth),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(t.radius.full),
                  child: SizedBox(
                    height: 2,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(color: c.vpnTrack),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: reduced ? ratio : 0.0,
                            end: ratio,
                          ),
                          duration: reduced ? Duration.zero : AppMotionV2.roll,
                          curve: AppMotionV2.decel,
                          builder: (context, value, _) => FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: value.clamp(0.0, 1.0),
                            child: ColoredBox(color: fillColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Keeps at least 24px of track beside long or enlarged text.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.max(0, constraints.maxWidth - 8 - 24),
              ),
              child: Text(
                label,
                style: t.text.caption.tabular.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
