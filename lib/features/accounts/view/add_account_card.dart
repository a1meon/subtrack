import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/quota_format.dart';
import '../../reader/open_read_flow.dart';
import '../../subscriptions/view/method_choice.dart';
import '../../subscriptions/view/open_subscription_editor.dart';
import 'direct_secret_sheet.dart';

/// "+ 添加账号" dashed card (docs/design/04 §2 point 4 + V2). Offers
/// direct-secret / web-read or manual entry depending on platform capabilities.
class AddAccountCard extends StatelessWidget {
  const AddAccountCard({super.key, required this.platform});

  final Platform platform;

  Future<void> _add(BuildContext context) async {
    final hasAuto =
        platform.supportsWebReader || supportsDirectSecret(platform);
    if (hasAuto) {
      final method = await showMethodChoiceSheet(context, platform);
      if (method == null || !context.mounted) return;
      if (method == AddMethod.read) {
        await openReadFlow(context, platformId: platform.id);
        return;
      }
      if (method == AddMethod.directSecret) {
        await openDirectSecretDialog(context, platform: platform);
        return;
      }
    }
    await openSubscriptionEditor(
      context,
      platformId: platform.id,
      newAccount: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: '添加 ${platform.name} 账号',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(t.radius.md),
        onTap: () => _add(context),
        child: CustomPaint(
          painter: _DashedBorder(
            color: t.colors.borderStrong,
            radius: t.radius.md,
          ),
          child: Padding(
            padding: EdgeInsets.all(t.space.s4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_rounded, size: 18, color: t.colors.accent),
                SizedBox(width: t.space.s1),
                Text(
                  '添加账号',
                  style: t.text.headline.copyWith(color: t.colors.accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  _DashedBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) =>
      old.color != color || old.radius != radius;
}
