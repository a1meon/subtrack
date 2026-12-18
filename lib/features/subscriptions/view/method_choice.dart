import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/read_channel.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/platform_avatar.dart';

/// How the user wants to add an account.
enum AddMethod {
  /// 「登录并自动读取」: the WebView read flow (F5).
  read,

  /// 「配置订阅链接 / API Key 并自动读取」: L1 direct secret read (V2).
  directSecret,

  /// 「手动填写」: the form.
  manual,
}

/// Step 2 of adding (docs/design/04 §3 + V2): automatic read (WebView or
/// L1 direct secret) or manual entry.
class MethodChoice extends StatelessWidget {
  const MethodChoice({
    super.key,
    required this.platform,
    required this.onRead,
    required this.onManual,
    this.onDirectSecret,
  });

  final Platform platform;
  final VoidCallback onRead;
  final VoidCallback onManual;
  final VoidCallback? onDirectSecret;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final directChannel = directSecretChannelFor(platform);
    final hasDirect = directChannel != null && onDirectSecret != null;
    final directTitle = directChannel == ReadChannel.subUrl
        ? '配置订阅链接并自动读取'
        : '配置 API Key 并自动读取';
    final directBody = directChannel == ReadChannel.subUrl
        ? '自动拉取剩余流量与到期日。链接仅存本机钥匙串，绝不上云。'
        : '自动查询当前 API 余额。Key 仅存本机钥匙串，绝不上云。';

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
        if (hasDirect) ...[
          _Option(
            icon: Icons.vpn_key_outlined,
            title: directTitle,
            tag: '推荐',
            body: directBody,
            onTap: onDirectSecret,
          ),
          SizedBox(height: t.space.s3),
        ],
        if (platform.supportsWebReader || !hasDirect) ...[
          _Option(
            icon: Icons.lock_rounded,
            title: '登录并自动读取',
            tag: hasDirect ? null : '推荐',
            body: '登录后自动获取套餐、价格和到期日。登录信息仅存本机。',
            onTap: onRead,
          ),
          SizedBox(height: t.space.s3),
        ],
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
      onDirectSecret: supportsDirectSecret(platform)
          ? () => Navigator.of(ctx).pop(AddMethod.directSecret)
          : null,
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
