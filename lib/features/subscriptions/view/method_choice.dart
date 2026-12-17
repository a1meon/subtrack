import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/platform_avatar.dart';

/// How the user wants to add an account.
enum AddMethod {
  /// 「登录并自动读取」: the read flow (F5).
  read,

  /// 「手动填写」: the form.
  manual,
}

/// Step 2 of adding (docs/design/04 §3): "登录并自动读取" or "手动填写".
/// Email import is phase two.
class MethodChoice extends StatelessWidget {
  const MethodChoice({
    super.key,
    required this.platform,
    required this.onRead,
    required this.onManual,
  });

  final Platform platform;
  final VoidCallback onRead;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: PlatformAvatar(platform: platform, size: 64)),
        SizedBox(height: t.space.s3),
        Text(
          '添加 ${platform.name}',
          textAlign: TextAlign.center,
          style: t.text.title2,
        ),
        SizedBox(height: t.space.s5),
        _Option(
          icon: Icons.lock_rounded,
          title: '登录并自动读取',
          tag: '推荐',
          body: '登录后自动获取套餐、价格和到期日。登录信息仅存本机。',
          onTap: onRead,
        ),
        SizedBox(height: t.space.s3),
        _Option(
          icon: Icons.edit_outlined,
          title: '手动填写',
          body: '自己填写套餐、价格和到期日，随时可以改。',
          onTap: onManual,
        ),
        SizedBox(height: t.space.s4),
        Center(
          child: Text(
            '从邮件账单导入 · 即将推出',
            style: t.text.footnote.copyWith(color: t.colors.textTertiary),
          ),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    this.tag,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title${tag == null ? '' : '（$tag）'}，$body',
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: AppCard(
          onTap: onTap,
          padding: EdgeInsets.all(t.space.s4),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: t.colors.accentSoft,
                  borderRadius: BorderRadius.circular(t.radius.sm),
                ),
                child: Icon(icon, size: 18, color: t.colors.accent),
              ),
              SizedBox(width: t.space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(title, style: t.text.headline)),
                        if (tag != null) ...[
                          SizedBox(width: t.space.s2),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: t.space.s1 + 2,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: t.colors.bgSubtle,
                              borderRadius: BorderRadius.circular(t.radius.xs),
                            ),
                            child: Text(
                              tag!,
                              style: t.text.caption.copyWith(
                                color: t.colors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      body,
                      style: t.text.subhead.copyWith(
                        color: t.colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (enabled)
                Icon(Icons.chevron_right_rounded, color: t.colors.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet / dialog version used by "+ 添加账号". Returns the chosen
/// method; null when dismissed.
Future<AddMethod?> showMethodChoiceSheet(
  BuildContext context,
  Platform platform,
) {
  final t = context.tokens;
  Widget body(BuildContext ctx) => Padding(
    padding: EdgeInsets.fromLTRB(t.space.s4, 0, t.space.s4, t.space.s6),
    child: MethodChoice(
      platform: platform,
      onRead: () => Navigator.of(ctx).pop(AddMethod.read),
      onManual: () => Navigator.of(ctx).pop(AddMethod.manual),
    ),
  );
  if (MediaQuery.sizeOf(context).width >= t.layout.breakpointMedium) {
    return showDialog<AddMethod>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: t.colors.bgCanvas,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: t.layout.sheetDesktop),
          child: SingleChildScrollView(
            padding: EdgeInsets.only(top: t.space.s6),
            child: body(ctx),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<AddMethod>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => SingleChildScrollView(child: body(ctx)),
  );
}
