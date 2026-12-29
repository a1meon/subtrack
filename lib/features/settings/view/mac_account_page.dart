import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../standalone/mac_email_auth.dart';
import '../sync_validation.dart';

/// Standalone identity only. No data service or account credentials on disk.
class MacAccountPage extends ConsumerStatefulWidget {
  const MacAccountPage({super.key});
  @override
  ConsumerState<MacAccountPage> createState() => _MacAccountPageState();
}

class _MacAccountPageState extends ConsumerState<MacAccountPage> {
  final _mail = TextEditingController();
  final _proof = TextEditingController();
  PendingSignIn? _pending;
  StreamSubscription<String>? _links;
  String? _error;
  bool _busy = false;
  int _seconds = 0;
  Timer? _cooldown;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
    });
  }

  @override
  void dispose() {
    unawaited(_links?.cancel());
    _cooldown?.cancel();
    _mail.dispose();
    _proof.dispose();
    super.dispose();
  }

  void _reset() {
    _cooldown?.cancel();
    _proof.clear();
    _seconds = 0;
    _pending = null;
    _error = null;
  }

  Future<void> _submit({bool resend = false, String? callback}) async {
    final pending = _pending;
    if (_busy || (resend && _seconds > 0)) return;
    if (callback != null && pending?.codeFrom(callback) == null) return;
    final email = pending?.email ?? normalizeSyncEmail(_mail.text);
    final issue = validateSyncEmail(email);
    if (issue != null) {
      setState(() => _error = issue);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final api = ref.read(macEmailApiProvider);
      if (pending != null && !resend) {
        final duration = callback == null
            ? await api.verify(email, _proof.text)
            : await api.finish(pending, callback);
        if (!mounted || pending != _pending) return;
        _reset();
        _mail.clear();
        ref.read(macAccountProvider.notifier).authenticated(email, duration);
      } else {
        // No listener, network call or clipboard access on entering the page.
        _links ??= ref.read(emailLinksProvider).listen((link) {
          if (mounted && _pending != null) unawaited(_submit(callback: link));
        }, onError: (Object _) {});
        final ticket = await api.requestCode(email);
        if (!mounted) return;
        _pending = ticket;
        _proof.clear();
        _seconds = 60;
        _cooldown?.cancel();
        _cooldown = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted || _seconds <= 1) timer.cancel();
          if (mounted) setState(() => _seconds--);
        });
      }
    } on Object catch (problem) {
      if (!mounted) return;
      _error = switch (problem) {
        EmailProblem.invalid => '请输入验证码，或粘贴邮件中的原始链接。',
        EmailProblem.expired => '验证失败，请检查验证码或重新发送邮件。',
        EmailProblem.limited => '操作过于频繁，请稍后再试。',
        EmailProblem.offline => '无法连接，请检查网络后重试。',
        EmailProblem.account => '请确认邮箱已注册后再试。',
        _ => '暂时无法登录，请稍后再试。',
      };
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(macAccountProvider);
    final t = context.tokens;
    final c = t.colors;
    final sent = _pending?.email;
    final note = t.text.subhead.copyWith(color: c.textSecondary, height: 1.55);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: c.borderDefault, width: .8),
    );
    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            if (Navigator.canPop(context))
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 0, 0),
                  child: IconButton(
                    tooltip: '返回',
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                    ),
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 414),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            24,
                            24,
                            24,
                            box.maxHeight > 450 ? 76 : 24,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: c.bgSubtle,
                                    borderRadius: BorderRadius.circular(19),
                                  ),
                                  child: Icon(
                                    email != null
                                        ? Icons.verified_user_outlined
                                        : sent == null
                                        ? Icons.alternate_email_rounded
                                        : Icons.mark_email_unread_outlined,
                                    color: c.textPrimary,
                                    size: 29,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                email != null
                                    ? '已登录'
                                    : sent == null
                                    ? '登录 SubTrack'
                                    : '查收登录邮件',
                                textAlign: TextAlign.center,
                                style: t.text.title1.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 25,
                                  letterSpacing: -.45,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                email ?? sent ?? '使用已注册的邮箱继续',
                                style: note,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 24),
                              if (email != null) ...[
                                AppButton(
                                  key: const ValueKey('mac_email_logout'),
                                  label: '退出登录',
                                  large: true,
                                  expand: true,
                                  onPressed: () => ref
                                      .read(macAccountProvider.notifier)
                                      .signOut(),
                                ),
                              ] else ...[
                                if (sent != null) ...[
                                  Text(
                                    '在这台设备上点邮件中的 Sign in 返回。\n也可直接粘贴邮件链接或输入验证码。',
                                    textAlign: TextAlign.center,
                                    style: note,
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                TextField(
                                  key: ValueKey(
                                    sent == null
                                        ? 'mac_email_address'
                                        : 'mac_email_proof',
                                  ),
                                  controller: sent == null ? _mail : _proof,
                                  enabled: !_busy,
                                  obscureText: sent != null,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  keyboardType: sent == null
                                      ? TextInputType.emailAddress
                                      : TextInputType.text,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _submit(),
                                  autofillHints: sent == null
                                      ? const [AutofillHints.email]
                                      : const [AutofillHints.oneTimeCode],
                                  style: t.text.body.copyWith(fontSize: 15),
                                  decoration: InputDecoration(
                                    hintText: sent == null
                                        ? '邮箱地址'
                                        : '验证码或邮件链接',
                                    prefixIcon: Icon(
                                      sent == null
                                          ? Icons.mail_outline_rounded
                                          : Icons.key_rounded,
                                      size: 19,
                                      color: c.textSecondary,
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                      horizontal: 14,
                                    ),
                                    filled: true,
                                    fillColor: c.bgCanvas,
                                    border: border,
                                    enabledBorder: border,
                                    focusedBorder: border.copyWith(
                                      borderSide: BorderSide(
                                        color: c.textPrimary,
                                        width: 1.3,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 10),
                                  Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      _error!,
                                      style: note.copyWith(color: c.dangerFg),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                AppButton.primary(
                                  key: const ValueKey('mac_email_submit'),
                                  label: sent == null ? '发送登录邮件' : '确认登录',
                                  loading: _busy,
                                  large: true,
                                  expand: true,
                                  onPressed: _busy ? null : _submit,
                                ),
                                if (sent != null)
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    children: [
                                      TextButton(
                                        onPressed: _busy
                                            ? null
                                            : () => setState(_reset),
                                        child: const Text('更换邮箱'),
                                      ),
                                      TextButton(
                                        onPressed: _busy || _seconds > 0
                                            ? null
                                            : () => _submit(resend: true),
                                        child: Text(
                                          _seconds > 0
                                              ? '重新发送 · $_seconds s'
                                              : '重新发送',
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                              const SizedBox(height: 21),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 13,
                                    color: c.textSecondary,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      '订阅仅保存在本机',
                                      style: t.text.footnote.copyWith(
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
