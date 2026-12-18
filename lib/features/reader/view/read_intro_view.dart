import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/local_only_badge.dart';
import '../../../shared/widgets/platform_avatar.dart';

/// ① 说明页 (V2.1 Editorial & Frameless Craft):
/// Unified frameless platform header, calm hairline list of guarantees,
/// borderless `bgSubtle` account label input for new accounts, high-contrast
/// primary CTA, and quiet bottom local-only note.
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
    final c = t.colors;
    final p = widget.platform;
    final isNew = widget.account == null;
    final other = widget.siblings
        .where((a) => a.id != widget.account?.id)
        .firstOrNull;
    final canContinue =
        !widget.busy &&
        (!isNew || (_label.text.trim().isNotEmpty && _labelError == null));

    Widget point(IconData icon, String title, String body) => Padding(
      padding: EdgeInsets.symmetric(vertical: t.space.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: c.bgSubtle,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: c.textSecondary),
          ),
          SizedBox(width: t.space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.text.headline),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: t.text.subhead.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final points = <Widget>[
      point(
        Icons.lock_outline_rounded,
        '登录信息只保存在这台设备',
        '保存在系统钥匙串和本账号独立的网页存储里，不上传云端，也不会同步到其他设备。',
      ),
      point(Icons.visibility_outlined, '只读取订阅信息', '仅读取套餐、价格和到期时间，不做任何修改或付款操作。'),
      point(Icons.replay_rounded, '随时断开', '在账号详情或设置里退出，本机登录数据立即清除。'),
      if (other != null)
        point(
          Icons.people_outline_rounded,
          '多个账号互不影响',
          '这个账号的登录和「${other.label}」完全分开。',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              t.space.s5,
              t.space.s5,
              t.space.s5,
              t.space.s4,
            ),
            children: [
              Row(
                children: [
                  PlatformAvatar(platform: p, size: 44),
                  SizedBox(width: t.space.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            '连接 ${p.name}',
                            style: t.text.title1.copyWith(
                              fontSize: t.isDesktop ? 19 : 21,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '登录后自动读取套餐、价格和下次扣费日期',
                          style: t.text.subhead.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: t.space.s4),
              const Divider(),
              for (var i = 0; i < points.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsetsDirectional.only(start: 42),
                    child: Divider(),
                  ),
                points[i],
              ],
              SizedBox(height: t.space.s4),
              if (isNew) ...[
                Text(
                  '账号备注',
                  style: t.text.footnote.copyWith(
                    fontWeight: FontWeight.w500,
                    color: c.textTertiary,
                  ),
                ),
                SizedBox(height: t.space.s1 + 2),
                TextField(
                  controller: _label,
                  autofocus: true,
                  maxLength: 60,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => canContinue ? _continue() : null,
                  decoration: InputDecoration(
                    hintText: '如 工作号、邮箱前缀',
                    helperText: '用来区分同平台的多个账号',
                    errorText: _labelError,
                    counterText: '',
                    filled: true,
                    fillColor: c.bgSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: c.borderStrong),
                    ),
                  ),
                ),
              ] else ...[
                const Divider(),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: t.space.s3),
                  child: Row(
                    children: [
                      Text(
                        '账号',
                        style: t.text.body.copyWith(color: c.textSecondary),
                      ),
                      const Spacer(),
                      Text(
                        widget.account!.label,
                        style: t.text.headline.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: t.space.s2),
              CheckboxListTile(
                value: _hide,
                onChanged: (v) => setState(() => _hide = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  '下次连接 ${p.name} 时不再显示',
                  style: t.text.subhead.copyWith(color: c.textSecondary),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            t.space.s5,
            t.space.s3,
            t.space.s5,
            t.space.s4 + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            color: c.bgCanvas,
            border: Border(
              top: BorderSide(
                color: c.borderHairline,
                width: t.isDesktop ? 1 : 0.5,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: t.isDesktop ? 40 : 48,
                child: FilledButton(
                  onPressed: canContinue ? _continue : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.textOnAccent,
                    disabledBackgroundColor: c.accent.withValues(alpha: 0.35),
                    disabledForegroundColor: c.textOnAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: t.text.body.copyWith(
                      fontSize: t.isDesktop ? 14 : 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: widget.busy
                      ? SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.textOnAccent,
                          ),
                        )
                      : const Text('继续登录'),
                ),
              ),
              SizedBox(height: t.space.s2),
              const LocalOnlyBadge(suffix: '本机独立会话 · 不上传密码'),
            ],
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
