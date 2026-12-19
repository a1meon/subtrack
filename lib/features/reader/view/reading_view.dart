import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/platform_avatar.dart';

/// ③ 读取中 (V2.1 Editorial & Frameless Craft):
/// Airy centred layout with borderless [PlatformAvatar], fine progress ring,
/// a neutral loading message, and an always-tappable lightweight「取消并返回」action.
class ReadingView extends StatelessWidget {
  const ReadingView({super.key, required this.platform, this.onCancel});

  final Platform platform;

  /// Immediately aborts the read and returns to the previous view.
  final VoidCallback? onCancel;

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
