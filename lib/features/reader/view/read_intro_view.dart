import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/deep_link_bridge.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/platform_avatar.dart';

/// ① 连接准备页: minimal platform header, optional account label field,
/// optional open-in-browser link, and primary CTA.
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

  /// Other accounts on the platform (label must be unique).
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
    final hPad = t.isDesktop ? 28.0 : 20.0;
    final homepageUri = p.homepageUrl != null
        ? Uri.tryParse(p.homepageUrl!)
        : null;
    final canContinue =
        !widget.busy &&
        (!isNew || (_label.text.trim().isNotEmpty && _labelError == null));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(hPad, t.space.s5, hPad, t.space.s4),
            children: [
              Row(
                children: [
                  PlatformAvatar(platform: p, size: 44),
                  SizedBox(width: t.space.s3),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        '连接 ${p.name}',
                        style: t.text.title1.copyWith(
                          fontSize: t.isDesktop ? 19 : 21,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: t.space.s4),
              const Divider(),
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
                Padding(
                  padding: EdgeInsets.symmetric(vertical: t.space.s2),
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
              SizedBox(height: t.space.s3),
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
              if (homepageUri != null) ...[
                SizedBox(height: t.space.s2),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    key: const ValueKey('read_intro_open_browser_button'),
                    label: '浏览器打开官网',
                    icon: Icons.open_in_new_rounded,
                    variant: AppButtonVariant.text,
                    onPressed: () => unawaited(
                      DeepLinkBridge.openExternalBrowserUrl(homepageUri),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            hPad,
            t.space.s3,
            hPad,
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
          child: SizedBox(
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
        ),
      ],
    );
  }

  void _continue() => widget.onContinue(
    label: widget.account == null ? _label.text.trim() : null,
    hideIntro: _hide,
  );
}
