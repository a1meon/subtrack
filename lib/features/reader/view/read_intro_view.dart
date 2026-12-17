import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/platform_avatar.dart';

/// ① 说明页 (docs/design/04 §4): what is read, where the login lives,
/// how to disconnect; asks for the account label of a new account.
class ReadIntroView extends StatefulWidget {
  const ReadIntroView({
    super.key,
    required this.platform,
    required this.account,
    required this.siblings,
    required this.onContinue,
    this.busy = false,
  });

  final Platform platform;

  /// null = a new account; the label field is shown.
  final Account? account;

  /// Other accounts on the platform (label must be unique; isolation note).
  final List<Account> siblings;

  /// [label] is null for an existing account; [hideIntro] is「不再显示」.
  final void Function({String? label, required bool hideIntro}) onContinue;
  final bool busy;

  @override
  State<ReadIntroView> createState() => _ReadIntroViewState();
}

class _ReadIntroViewState extends State<ReadIntroView> {
  final _label = TextEditingController();
  bool _hide = false;

  @override
  void initState() {
    super.initState();
    _label.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  String? get _labelError {
    final v = _label.text.trim();
    if (v.isEmpty) return null;
    if (widget.siblings.any((a) => a.label == v)) return '这个平台已有同名账号';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final p = widget.platform;
    final isNew = widget.account == null;
    final other = widget.siblings
        .where((a) => a.id != widget.account?.id)
        .firstOrNull;
    final canContinue =
        !widget.busy &&
        (!isNew || (_label.text.trim().isNotEmpty && _labelError == null));

    Widget point(IconData icon, String title, String body) => Padding(
      padding: EdgeInsets.only(bottom: t.space.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: t.colors.accent),
          SizedBox(width: t.space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.text.headline),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: t.text.subhead.copyWith(color: t.colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        t.space.s5,
        t.space.s6,
        t.space.s5,
        t.space.s6,
      ),
      children: [
        Center(child: PlatformAvatar(platform: p, size: 64)),
        SizedBox(height: t.space.s3),
        Semantics(
          header: true,
          child: Text(
            '连接 ${p.name}',
            textAlign: TextAlign.center,
            style: t.text.title1,
          ),
        ),
        SizedBox(height: t.space.s2),
        Text(
          '登录后，SubTrack 会读取你的套餐、价格和下次扣费日期。',
          textAlign: TextAlign.center,
          style: t.text.callout.copyWith(color: t.colors.textSecondary),
        ),
        SizedBox(height: t.space.s6),
        point(
          Icons.lock_rounded,
          '登录信息只保存在这台设备',
          '保存在系统钥匙串和本账号独立的网页存储里，不上传云端，也不会同步到你的其他设备。',
        ),
        point(
          Icons.visibility_outlined,
          '只读取订阅信息',
          '不读取聊天记录或其他内容，不做任何修改或付款操作。',
        ),
        point(Icons.replay_rounded, '随时断开', '在账号卡或设置里退出，本机登录数据立即清除。'),
        if (other != null)
          point(
            Icons.people_outline_rounded,
            '多个账号互不影响',
            '这个账号的登录和「${other.label}」完全分开。',
          ),
        if (isNew) ...[
          SizedBox(height: t.space.s2),
          TextField(
            controller: _label,
            autofocus: true,
            maxLength: 60,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => canContinue ? _continue() : null,
            decoration: InputDecoration(
              labelText: '账号备注',
              hintText: '如 工作号、邮箱前缀',
              helperText: '用来区分同平台的多个账号',
              errorText: _labelError,
              counterText: '',
            ),
          ),
        ] else
          Text(
            '账号：${widget.account!.label}',
            style: t.text.callout.copyWith(color: t.colors.textSecondary),
          ),
        SizedBox(height: t.space.s4),
        AppButton.primary(
          label: '继续登录',
          large: true,
          expand: true,
          loading: widget.busy,
          onPressed: canContinue ? _continue : null,
        ),
        SizedBox(height: t.space.s2),
        CheckboxListTile(
          value: _hide,
          onChanged: (v) => setState(() => _hide = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(
            '下次连接 ${p.name} 时不再显示',
            style: t.text.subhead.copyWith(color: t.colors.textSecondary),
          ),
        ),
      ],
    );
  }

  void _continue() => widget.onContinue(
    label: widget.account == null ? _label.text.trim() : null,
    hideIntro: _hide,
  );
}
