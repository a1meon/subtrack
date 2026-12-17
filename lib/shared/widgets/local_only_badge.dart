import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';

/// Fixed copy explaining where platform logins live (docs/design/02 §9).
const localOnlyExplanation =
    '平台登录信息保存在本机钥匙串和独立的网页存储中，不会上传到云端，'
    '也不会在你的其他设备间同步。在另一台设备上需要重新登录。';

/// Lock mark + "仅存本机"; tap shows the explanation. Used wherever
/// platform logins are mentioned so the privacy message is consistent.
class LocalOnlyBadge extends StatelessWidget {
  const LocalOnlyBadge({super.key, this.suffix, this.filled = false});

  /// Extra text after the badge, e.g. "· 上次读取 今天 09:12".
  final String? suffix;

  /// Accent-soft pill background (platform capability hint).
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = filled ? t.colors.textSecondary : t.colors.textTertiary;
    final style = t.text.footnote.copyWith(color: color);
    final content = Row(
      children: [
        Icon(Icons.lock_rounded, size: 13, color: color),
        SizedBox(width: t.space.s1),
        Expanded(
          child: Text(
            suffix == null ? '登录信息仅存本机' : '登录信息仅存本机 · $suffix',
            style: style,
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      hint: '查看说明',
      child: InkWell(
        borderRadius: BorderRadius.circular(t.radius.sm),
        onTap: () => _explain(context),
        child: filled
            ? Container(
                padding: EdgeInsets.symmetric(
                  horizontal: t.space.s3,
                  vertical: t.space.s2 + 2,
                ),
                decoration: BoxDecoration(
                  color: t.colors.accentSoft,
                  borderRadius: BorderRadius.circular(t.radius.sm),
                ),
                child: content,
              )
            : Padding(
                padding: EdgeInsets.symmetric(vertical: t.space.s1),
                child: content,
              ),
      ),
    );
  }

  static Future<void> _explain(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(Icons.lock_rounded, color: context.tokens.colors.accent),
      title: const Text('仅存本机'),
      content: const Text(localOnlyExplanation),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('知道了'),
        ),
      ],
    ),
  );
}
