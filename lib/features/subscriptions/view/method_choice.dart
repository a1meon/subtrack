import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/read_channel.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/local_only_badge.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/tactile_scale.dart';

/// How the user wants to add an account.
enum AddMethod {
  /// 「登录并自动读取」: the WebView read flow (F5).
  read,

  /// 「配置订阅链接 / API Key 并自动读取」: L1 direct secret read (V2).
  directSecret,

  /// 「手动填写」: the form.
  manual,
}

/// Step 2 of adding (V2.1 Editorial & Frameless Craft):
/// Unified frameless platform header + borderless `bgSubtle` option rows.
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
    final c = t.colors;
    final directChannel = directSecretChannelFor(platform);
    final hasDirect = directChannel != null && onDirectSecret != null;
    final directTitle = directChannel == ReadChannel.subUrl
        ? '配置订阅链接并自动读取'
        : '配置 API Key 并自动读取';
    final directBody = directChannel == ReadChannel.subUrl
        ? '自动拉取剩余流量与到期日，链接仅存本机钥匙串。'
        : '自动查询当前 API 余额，Key 仅存本机钥匙串。';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: t.space.s1, bottom: t.space.s4),
          child: Row(
            children: [
              PlatformAvatar(platform: platform, size: 44),
              SizedBox(width: t.space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '添加 ${platform.name}',
                      style: t.text.title1.copyWith(
                        fontSize: t.isDesktop ? 19 : 21,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '选择接入方式，之后随时可以调整',
                      style: t.text.subhead.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        SizedBox(height: t.space.s4),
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
            icon: Icons.lock_outline_rounded,
            title: '登录并自动读取',
            tag: hasDirect ? null : '推荐',
            body: '登录后自动获取套餐、价格和到期日。',
            onTap: onRead,
          ),
          SizedBox(height: t.space.s3),
        ],
        _Option(
          icon: Icons.edit_outlined,
          title: '手动填写',
          body: '自己填写套餐、价格和到期日，随时可以修改。',
          onTap: onManual,
        ),
        SizedBox(height: t.space.s5),
        const LocalOnlyBadge(suffix: '账号凭据仅保存在本机，不会上传云端'),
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
    final c = t.colors;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title${tag == null ? '' : '（$tag）'}，$body',
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: TactileScale(
          enabled: enabled,
          child: Material(
            color: c.bgSubtle,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              hoverColor: c.bgHover,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c.bgThumb,
                        borderRadius: BorderRadius.circular(t.radius.sm),
                      ),
                      child: Icon(icon, size: 18, color: c.textPrimary),
                    ),
                    SizedBox(width: t.space.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  style: t.text.headline.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (tag != null) ...[
                                SizedBox(width: t.space.s2),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.accent,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    tag!,
                                    style: t.text.caption.copyWith(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.textOnAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            body,
                            style: t.text.subhead.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (enabled) ...[
                      SizedBox(width: t.space.s2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: c.textTertiary,
                      ),
                    ],
                  ],
                ),
              ),
            ),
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
  final c = t.colors;
  Widget body(BuildContext ctx) => Padding(
    padding: EdgeInsets.fromLTRB(
      t.space.s4,
      t.space.s3,
      t.space.s4,
      t.space.s6,
    ),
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
        backgroundColor: c.bgSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radius.lg),
          side: BorderSide(color: c.borderDefault, width: 0.5),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: t.layout.sheetDesktop),
          child: SingleChildScrollView(
            padding: EdgeInsets.only(top: t.space.s3),
            child: body(ctx),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<AddMethod>(
    context: context,
    backgroundColor: c.bgCanvas,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => SingleChildScrollView(child: body(ctx)),
  );
}
