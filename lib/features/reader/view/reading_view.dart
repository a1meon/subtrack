import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/platform_avatar.dart';

/// ③ 读取中 (V2.1 Editorial & Frameless Craft):
/// Airy centred layout with borderless [PlatformAvatar], fine progress ring,
/// concise status stages, and an always-tappable lightweight「取消并返回」action.
class ReadingView extends StatelessWidget {
  const ReadingView({
    super.key,
    required this.platform,
    required this.stage,
    this.onCancel,
  });

  final Platform platform;

  /// Index of the running stage (earlier ones are done).
  final int stage;

  /// Immediately aborts the read and returns to the previous view.
  final VoidCallback? onCancel;

  static const stages = ['验证登录', '打开账单页', '解析订阅'];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(t.space.s6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.square(
                        dimension: 72,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.75,
                          color: c.textPrimary,
                          backgroundColor: c.borderHairline,
                        ),
                      ),
                      PlatformAvatar(platform: platform, size: 52),
                    ],
                  ),
                ),
              ),
              SizedBox(height: t.space.s4),
              Text(
                '正在读取 ${platform.name}',
                textAlign: TextAlign.center,
                style: t.text.title2,
              ),
              SizedBox(height: t.space.s1),
              Text(
                '正在读取套餐与到期时间…',
                textAlign: TextAlign.center,
                style: t.text.callout.copyWith(color: c.textSecondary),
              ),
              SizedBox(height: t.space.s5),
              for (var i = 0; i < stages.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsetsDirectional.only(start: 34),
                    child: Divider(),
                  ),
                _StageRow(label: stages[i], state: i.compareTo(stage)),
              ],
              if (onCancel != null) ...[
                SizedBox(height: t.space.s6),
                Center(
                  child: AppButton(
                    key: const ValueKey('reading_cancel_button'),
                    label: '取消并返回',
                    variant: AppButtonVariant.secondary,
                    onPressed: onCancel,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({required this.label, required this.state});

  final String label;

  /// < 0 done, 0 running, > 0 waiting.
  final int state;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final Widget mark;
    final String status;
    if (state < 0) {
      mark = Icon(Icons.check_rounded, size: 17, color: c.okFg);
      status = '已完成';
    } else if (state == 0) {
      mark = SizedBox.square(
        dimension: 14,
        child: CircularProgressIndicator(strokeWidth: 1.75, color: c.accent),
      );
      status = '进行中';
    } else {
      mark = Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: c.borderStrong,
          shape: BoxShape.circle,
        ),
      );
      status = '等待中';
    }
    return Semantics(
      label: '$label，$status',
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s2 + 2),
        child: Row(
          children: [
            SizedBox(width: 22, child: Center(child: mark)),
            SizedBox(width: t.space.s3),
            Text(
              state == 0 ? '$label…' : label,
              style: t.text.body.copyWith(
                color: state > 0 ? c.textTertiary : c.textPrimary,
                fontWeight: state == 0 ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
