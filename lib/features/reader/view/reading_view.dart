import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/platform_avatar.dart';

/// ③ 读取中: `验证登录 ✓ → 打开账单页 … → 解析订阅` (docs/design/04 §4).
class ReadingView extends StatelessWidget {
  const ReadingView({super.key, required this.platform, required this.stage});

  final Platform platform;

  /// Index of the running stage (earlier ones are done).
  final int stage;

  static const stages = ['验证登录', '打开账单页', '解析订阅'];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(t.space.s6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: PlatformAvatar(platform: platform, size: 56)),
              SizedBox(height: t.space.s3),
              Text(
                '正在读取 ${platform.name}',
                textAlign: TextAlign.center,
                style: t.text.title2,
              ),
              SizedBox(height: t.space.s5),
              for (var i = 0; i < stages.length; i++)
                _StageRow(label: stages[i], state: i.compareTo(stage)),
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
      mark = Icon(Icons.check_circle_rounded, size: 20, color: c.okSolid);
      status = '已完成';
    } else if (state == 0) {
      mark = SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
      );
      status = '进行中';
    } else {
      mark = Icon(
        Icons.radio_button_unchecked_rounded,
        size: 20,
        color: c.textTertiary,
      );
      status = '等待中';
    }
    return Semantics(
      label: '$label，$status',
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s2),
        child: Row(
          children: [
            SizedBox(width: 24, child: Center(child: mark)),
            SizedBox(width: t.space.s3),
            Text(
              state == 0 ? '$label…' : label,
              style: t.text.body.copyWith(
                color: state > 0 ? c.textTertiary : c.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
