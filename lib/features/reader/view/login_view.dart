import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/login_spec.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/app_button.dart';
import '../login_web_view.dart';

/// Sign-in hosts of third-party providers; inside an embedded web view
/// these logins are usually refused (docs/design/04 §4 ②).
const thirdPartyLoginHosts = {
  'accounts.google.com',
  'appleid.apple.com',
  'login.microsoftonline.com',
  'login.live.com',
  'github.com',
};

/// ② 内嵌网页登录: own top bar (取消 · 🔒 domain · 完成), privacy strip,
/// off-site / third-party warnings and the "已登录，正在读取…" bar.
class LoginView extends ConsumerStatefulWidget {
  const LoginView({
    super.key,
    required this.platform,
    required this.spec,
    required this.onCancel,
    required this.onLoggedIn,
    required this.onRelogin,
    required this.onManual,
    this.detectDelay = const Duration(milliseconds: 900),
  });

  final Platform platform;
  final LoginSpec spec;
  final VoidCallback onCancel;

  /// Login detected by the rule, or confirmed with「完成」.
  final VoidCallback onLoggedIn;
  final VoidCallback onRelogin;
  final VoidCallback onManual;

  /// How long the green "已登录" bar shows before reading starts.
  final Duration detectDelay;

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  late Uri _url = widget.spec.loginUrl;
  bool _loggedIn = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onUrl(Uri url) {
    if (!mounted || _loggedIn) return;
    setState(() => _url = url);
    if (widget.spec.isLoggedIn(url)) {
      setState(() => _loggedIn = true);
      _timer = Timer(widget.detectDelay, widget.onLoggedIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final host = _url.host;
    final thirdParty = thirdPartyLoginHosts.contains(host);
    final offSite = !thirdParty && !widget.spec.allowsHost(host);
    final buildWebView = ref.watch(loginWebViewBuilderProvider);

    final barColor = offSite ? c.warningBg : c.bgElevated;
    final label = t.text.body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: EdgeInsets.symmetric(horizontal: t.space.s2),
          decoration: BoxDecoration(
            color: barColor,
            border: Border(bottom: BorderSide(color: c.borderDefault)),
          ),
          child: Row(
            children: [
              TextButton(
                onPressed: widget.onCancel,
                child: Text('取消', style: label.copyWith(color: c.accent)),
              ),
              Expanded(
                child: Semantics(
                  label: '当前网址 $host',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        offSite ? Icons.warning_rounded : Icons.lock_rounded,
                        size: 14,
                        color: offSite ? c.warningFg : c.okFg,
                      ),
                      SizedBox(width: t.space.s1),
                      Flexible(
                        child: Text(
                          host,
                          overflow: TextOverflow.ellipsis,
                          style: t.text.headline.copyWith(
                            color: offSite ? c.warningFg : c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: _loggedIn ? null : widget.onLoggedIn,
                child: Text(
                  '完成',
                  style: label.copyWith(
                    fontWeight: FontWeight.w600,
                    color: _loggedIn ? c.textTertiary : c.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_loggedIn)
          _Strip(
            color: c.okBg,
            fg: c.okFg,
            icon: Icons.check_circle_rounded,
            text: '已登录，正在读取…',
          )
        else if (thirdParty)
          _Strip(
            color: c.warningBg,
            fg: c.warningFg,
            icon: Icons.warning_rounded,
            text: '第三方登录可能无法在这里完成，请改用邮箱和密码登录，或改为手动填写',
            actions: [
              AppButton(label: '重新登录', onPressed: widget.onRelogin),
              AppButton(label: '手动填写', onPressed: widget.onManual),
            ],
          )
        else if (offSite)
          _Strip(
            color: c.warningBg,
            fg: c.warningFg,
            icon: Icons.warning_rounded,
            text: '你已离开 ${widget.platform.name} 官方页面',
          )
        else
          _Strip(
            color: c.bgSubtle,
            fg: c.textSecondary,
            icon: Icons.shield_outlined,
            text: '在此登录不会把密码发给 SubTrack',
          ),
        Expanded(child: buildWebView(context, widget.spec, _onUrl)),
      ],
    );
  }
}

class _Strip extends StatelessWidget {
  const _Strip({
    required this.color,
    required this.fg,
    required this.icon,
    required this.text,
    this.actions = const [],
  });

  final Color color;
  final Color fg;
  final IconData icon;
  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final message = Row(
      children: [
        Icon(icon, size: 15, color: fg),
        SizedBox(width: t.space.s2),
        Expanded(
          child: Text(text, style: t.text.footnote.copyWith(color: fg)),
        ),
      ],
    );
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        color: color,
        padding: EdgeInsets.symmetric(
          horizontal: t.space.s4,
          vertical: t.space.s2,
        ),
        child: actions.isEmpty
            ? message
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  message,
                  SizedBox(height: t.space.s2),
                  Wrap(
                    spacing: t.space.s2,
                    runSpacing: t.space.s2,
                    children: actions,
                  ),
                ],
              ),
      ),
    );
  }
}
