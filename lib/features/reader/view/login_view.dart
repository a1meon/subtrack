import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/env.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/credential_vault.dart';
import '../../../domain/entities/login_spec.dart';
import '../../../domain/entities/platform.dart';
import '../../../reader/login_autofill_bridge.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../../shared/widgets/toast.dart';
import '../login_web_view.dart';
import '../read_flow_controller.dart';
import 'browser_login_actions.dart';

/// Sign-in hosts of third-party providers; inside an embedded web view
/// these logins are usually refused (docs/design/04 §4 ②).
const thirdPartyLoginHosts = {
  'accounts.google.com',
  'appleid.apple.com',
  'login.microsoftonline.com',
  'login.live.com',
  'github.com',
};

/// Keep fallback actions and navigation feedback outside the WKWebView.
class LoginView extends ConsumerStatefulWidget {
  const LoginView({
    super.key,
    required this.platform,
    required this.spec,
    required this.onCancel,
    required this.onTryRead,
    required this.onRelogin,
    required this.onManual,
    this.accountId,
    this.autofillBridge,
    this.autoRead = AutoRead.idle,
    this.onAutoRead,
  });

  final Platform platform;
  final LoginSpec spec;
  final VoidCallback onCancel;

  /// Explicit request to try reading, never evidence of authentication.
  final VoidCallback onTryRead;

  /// Called once the page looks signed in. The reader decides whether it
  /// really is; this view stays up until then.
  final VoidCallback? onAutoRead;
  final AutoRead autoRead;
  final VoidCallback onRelogin;
  final VoidCallback onManual;

  /// Current account id for prioritizing same-account credentials.
  final String? accountId;

  /// Optional bridge override for deterministic widget tests.
  final LoginAutofillBridge? autofillBridge;

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView>
    with SingleTickerProviderStateMixin {
  late Uri _url = widget.spec.loginUrl;
  String? _notice;
  bool _cancelled = false;
  Timer? _startDeadline;
  Timer? _saveFadeTimer;
  Timer? _autoReadTimer;
  Timer? _openingTimer;

  /// The document may be loaded long before the page has drawn its form.
  bool _opening = true;
  int _autoReadRetries = 0;
  bool _leftLoginUrl = false;

  late final AnimationController _progressCtrl;
  bool _showProgress = true;

  late final LoginAutofillBridge _bridge;
  late final bool _ownsBridge;
  StreamSubscription<LoginAutofillEvent>? _eventSub;

  List<SavedCredentialMeta> _candidates = const [];
  SavedCredentialMeta? _autoFilled;
  CredentialDraftCapturedEvent? _pendingDraft;
  bool _savingDraft = false;
  bool _savedConfirmed = false;
  bool _dismissedAutofillBar = false;

  /// The save bar is on screen and the user has not chosen yet.
  bool get _awaitingDraftDecision => _pendingDraft != null && !_savedConfirmed;

  @override
  void initState() {
    super.initState();
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _progressCtrl.animateTo(0.82, curve: Curves.easeOutCubic);

    _startDeadline = Timer(
      const Duration(seconds: 30),
      () => _onStatus('timeout'),
    );
    _openingTimer = Timer(const Duration(seconds: 25), _pageReady);
    final provided = widget.autofillBridge;
    if (provided != null) {
      _bridge = provided;
      _ownsBridge = false;
    } else {
      _bridge = LoginAutofillBridge(
        vault: ref.read(credentialVaultProvider),
        accountId: widget.accountId,
        autoSaveOnSubmit: false,
      );
      _ownsBridge = true;
    }
    _eventSub = _bridge.events.listen(_onAutofillEvent);
  }

  void _pageReady() {
    _openingTimer?.cancel();
    if (_cancelled || !mounted || !_opening) return;
    setState(() => _opening = false);
  }

  @override
  void didUpdateWidget(LoginView old) {
    super.didUpdateWidget(old);
    // Cookies can land a moment after the redirect: look again, twice.
    if (old.autoRead == AutoRead.running &&
        widget.autoRead == AutoRead.notLoggedIn &&
        _autoReadRetries < 2) {
      _autoReadRetries++;
      _scheduleAutoRead(const Duration(seconds: 3));
    }
  }

  static final _signInUrl = RegExp(
    r'(^|[./_-])(log-?in|sign-?in|sign-?up|register|auth\w*|oauth\d?|sso|'
    r'passport|accounts?\.google|verify|challenge|callback)([./_?-]|$)',
    caseSensitive: false,
  );

  /// Left the sign-in pages, so a read is worth a try. Deliberately broad:
  /// sites often land on their home page, which rules do not count as signed
  /// in, and the reader checks the session anyway.
  bool get _mayBeLoggedIn {
    if (widget.spec.isLoggedIn(_url)) return true;
    if (_signInUrl.hasMatch('${_url.host}${_url.path}')) return false;
    return _leftLoginUrl;
  }

  /// Waits for redirects to settle and for the save-password choice.
  void _scheduleAutoRead([Duration delay = const Duration(milliseconds: 900)]) {
    _autoReadTimer?.cancel();
    if (_cancelled || widget.onAutoRead == null) return;
    if (!_mayBeLoggedIn) return;
    _autoReadTimer = Timer(delay, () {
      if (_cancelled || !mounted || _awaitingDraftDecision) return;
      widget.onAutoRead?.call();
    });
  }

  void _finishProgress() {
    if (_cancelled || !mounted || !_showProgress) return;
    _progressCtrl
        .animateTo(
          1.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        )
        .then((_) {
          if (mounted && !_cancelled) {
            setState(() => _showProgress = false);
          }
        });
  }

  /// Immediately exits without awaiting any async teardown.
  void _handleBack() {
    if (_cancelled) return;
    _cancelled = true;
    _startDeadline?.cancel();
    _saveFadeTimer?.cancel();
    _autoReadTimer?.cancel();
    _openingTimer?.cancel();
    widget.onCancel();
    if (_ownsBridge) {
      unawaited(_bridge.dispose().catchError((Object _) {}));
    }
  }

  @override
  void dispose() {
    _cancelled = true;
    _startDeadline?.cancel();
    _saveFadeTimer?.cancel();
    _autoReadTimer?.cancel();
    _openingTimer?.cancel();
    _progressCtrl.dispose();
    unawaited(_eventSub?.cancel().catchError((Object _) {}));
    if (_ownsBridge) {
      unawaited(_bridge.dispose().catchError((Object _) {}));
    }
    super.dispose();
  }

  void _onAutofillEvent(LoginAutofillEvent event) {
    if (_cancelled || !mounted) return;
    switch (event) {
      case BlockedThirdPartyAuthEvent(:final providerHost):
        _blocked(providerHost);
      case LoginFormCredentialsEvent(:final credentials):
        _finishProgress();
        setState(() {
          _candidates = credentials;
          if (credentials.isNotEmpty) {
            _dismissedAutofillBar = false;
          }
        });
      case CredentialAutoFilledEvent(:final credential):
        setState(() {
          _autoFilled = credential;
          _dismissedAutofillBar = false;
        });
      case CredentialDraftCapturedEvent():
        _saveFadeTimer?.cancel();
        setState(() {
          _pendingDraft = event;
          _savedConfirmed = false;
          _savingDraft = false;
          _dismissedAutofillBar = false;
        });

      case CredentialSavedEvent(:final credential):
        _scheduleAutoRead();
        setState(() {
          _savingDraft = false;
          _savedConfirmed = true;
          _autoFilled = credential;
        });
        _saveFadeTimer?.cancel();
        _saveFadeTimer = Timer(const Duration(milliseconds: 1400), () {
          if (_cancelled || !mounted) return;
          setState(() {
            _pendingDraft = null;
            _savedConfirmed = false;
          });
        });
    }
  }

  /// The current notice is about a sign-in the bill can replace.
  bool _viaBill = false;

  void _blocked(String host) {
    if (_cancelled || !mounted) return;
    final name = switch (host) {
      'accounts.google.com' => 'Google',
      'appleid.apple.com' || 'account.apple.com' => 'Apple',
      'login.microsoftonline.com' || 'login.live.com' => 'Microsoft',
      'github.com' => 'GitHub',
      _ => '第三方',
    };
    _startDeadline?.cancel();
    _finishProgress();
    // Claude signs the same address in by email; ChatGPT accounts must keep
    // using the method they were created with.
    final advice = widget.platform.id == 'claude'
        ? '可在下方页面输入同一个邮箱，用邮件登录'
        : widget.platform.id == 'chatgpt'
        ? '用邮箱注册的账号可在下方登录'
        : '请用邮箱登录原账号';
    _viaBill = BrowserLoginActions.canPasteBill(widget.platform);
    final other = _viaBill ? '或从浏览器粘贴账单' : '或手动填写';
    setState(() => _notice = '$name 不能在应用内登录。$advice，$other。');
  }

  void _onStatus(String status) {
    if (_cancelled || !mounted) return;
    _startDeadline?.cancel();
    if (status == 'loading') {
      setState(() => _notice = null);
      return;
    }
    _finishProgress();
    final notice = switch (status) {
      'blocked' => '已阻止站外跳转，可在浏览器中继续。',
      'failed' => '登录页加载失败，请重试。',
      'timeout' => '登录页加载超时，请重试。',
      'blank' => '新窗口未加载内容，请重试。',
      _ => null,
    };
    if (notice != null) {
      setState(() {
        _notice = notice;
        _viaBill = false;
      });
    }
  }

  void _onUrl(Uri url) {
    if (_cancelled || !mounted) return;
    if (thirdPartyLoginHosts.contains(url.host)) return _blocked(url.host);
    if (!widget.spec.allowsHost(url.host) || url.scheme != 'https') {
      return _onStatus('blocked');
    }
    _bridge.handleUrlChanged(url);
    if (url.host != widget.spec.loginUrl.host ||
        url.path != widget.spec.loginUrl.path) {
      _leftLoginUrl = true;
    }
    setState(() => _url = url);
    _autoReadRetries = 0;
    _scheduleAutoRead();
  }

  /// Stages a submitted login for the save bar, unless it is exactly the
  /// saved login that was just filled in (nothing new to save).
  Future<void> _onCredentialSubmitted(
    String origin,
    String username,
    String password,
  ) async {
    if (_cancelled || !AppEnv.savesPlatformLogins) return;
    final filled = _autoFilled;
    final canonical = normalizeCanonicalOrigin(origin);
    if (filled != null &&
        canonical != null &&
        filled.username == username.trim()) {
      try {
        final saved = await ref
            .read(credentialVaultProvider)
            .readById(filled.id, expectedOrigin: canonical);
        if (_cancelled) return;
        if (saved?.password == password) return;
      } on Object {
        // Keychain unreadable: ask as usual.
      }
    }
    if (_cancelled) return;
    await _bridge.handleCredentialSubmitted(origin, username, password);
  }

  Future<void> _saveDraft() async {
    if (_cancelled || _savingDraft || _pendingDraft == null) return;
    setState(() => _savingDraft = true);
    final saved = await _bridge.commitPendingDraft();
    if (_cancelled || !mounted) return;
    if (saved == null) {
      setState(() {
        _savingDraft = false;
        _pendingDraft = null;
      });
      showToast(context, '没有保存：本机钥匙串暂时不可用');
      _scheduleAutoRead();
    }
  }

  void _discardDraft() {
    if (_cancelled) return;
    _bridge.clearPendingDraft();
    setState(() {
      _pendingDraft = null;
      _savedConfirmed = false;
    });
    _scheduleAutoRead();
  }

  Future<void> _fillCredential(SavedCredentialMeta cred) async {
    if (_cancelled) return;
    await _bridge.fillSavedCredential(cred.id, expectedOrigin: cred.origin);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final host = _url.host;
    final thirdParty = thirdPartyLoginHosts.contains(host);
    final offSite = !thirdParty && !widget.spec.allowsHost(host);
    final buildWebView = ref.watch(loginWebViewBuilderProvider);
    final reduced = AppMotionV2.isReduced(context);

    final showDraftBar = _pendingDraft != null || _savedConfirmed;
    final showAutofillBar =
        !showDraftBar &&
        !_dismissedAutofillBar &&
        (_autoFilled != null || _candidates.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Single-layer V2.1 Editorial top bar.
        Container(
          color: c.bgCanvas,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 54),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: t.space.s2),
                  child: Row(
                    children: [
                      TextButton(
                        key: const ValueKey('login_view_back_button'),
                        onPressed: _handleBack,
                        style: TextButton.styleFrom(
                          foregroundColor: c.textPrimary,
                          minimumSize: const Size(64, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          tapTargetSize: MaterialTapTargetSize.padded,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 15,
                              color: c.textPrimary,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '返回',
                              style: t.text.body.copyWith(
                                fontSize: t.isDesktop ? 13.5 : 15,
                                color: c.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          label: '连接 ${widget.platform.name}，当前网址 $host',
                          excludeSemantics: true,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '连接 ${widget.platform.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.text.headline.copyWith(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    offSite
                                        ? Icons.info_outline_rounded
                                        : Icons.lock_outline_rounded,
                                    size: 11,
                                    color: offSite
                                        ? c.warningFg
                                        : c.textTertiary,
                                  ),
                                  const SizedBox(width: 3),
                                  Flexible(
                                    child: Text(
                                      host,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.text.caption.copyWith(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w400,
                                        color: offSite
                                            ? c.warningFg
                                            : c.textTertiary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      TextButton(
                        key: const ValueKey('login_view_finish_button'),
                        onPressed: _awaitingDraftDecision
                            ? null
                            : widget.onTryRead,
                        child: const Text('尝试读取'),
                      ),
                    ],
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height < 420
                      ? 110
                      : 195,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_notice != null)
                        Row(
                          key: const ValueKey('blocked_oauth_banner'),
                          children: [
                            Expanded(
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  _notice!,
                                  style: t.text.footnote.copyWith(
                                    color: c.warningFg,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: '关闭提示',
                              onPressed: () => setState(() => _notice = null),
                              icon: const Icon(Icons.close_rounded, size: 17),
                            ),
                          ],
                        ),
                      if (_notice != null)
                        BrowserLoginActions(
                          platform: widget.platform,
                          onManual: widget.onManual,
                          onRetry: widget.onRelogin,
                          viaBill: _viaBill,
                        )
                      else
                        _AutoReadStatus(
                          state: widget.autoRead,
                          opening: _opening,
                          onManual: widget.onManual,
                        ),
                    ],
                  ),
                ),
              ),
              // Hairline divider with optional 1.5px fine loading progress line.
              SizedBox(
                height: 1.5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: t.isDesktop ? 1 : 0.5,
                        color: c.borderHairline,
                      ),
                    ),
                    if (_showProgress)
                      AnimatedBuilder(
                        animation: _progressCtrl,
                        builder: (context, _) => FractionallySizedBox(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: _progressCtrl.value.clamp(0.0, 1.0),
                          child: ColoredBox(color: c.textPrimary),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Full-bleed WebView strictly below the top bar inside ClipRect so
        // native PlatformView never overlaps top-bar hit targets.
        Expanded(
          child: ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: buildWebView(
                    context,
                    widget.spec,
                    _onUrl,
                    onViewCreated: _bridge.attachView,
                    onNavigationStatus: _onStatus,
                    onBlockedThirdPartyAuth:
                        _bridge.handleBlockedThirdPartyAuth,
                    onLoginFormDetected: (origin, hasPwd) {
                      _pageReady();
                      unawaited(
                        _bridge.handleLoginFormDetected(origin, hasPwd),
                      );
                    },
                    onCredentialSubmitted: (origin, user, pwd) =>
                        unawaited(_onCredentialSubmitted(origin, user, pwd)),
                  ),
                ),
                if (showDraftBar || showAutofillBar)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16 + MediaQuery.paddingOf(context).bottom,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: AnimatedSwitcher(
                          duration: reduced
                              ? AppMotionV2.reduced
                              : AppMotionV2.smooth,
                          switchInCurve: reduced
                              ? Curves.linear
                              : SpringCurve(AppMotionV2.springGentle),
                          switchOutCurve: AppMotionV2.exit,
                          transitionBuilder: (child, anim) {
                            if (reduced) {
                              return FadeTransition(
                                opacity: anim,
                                child: child,
                              );
                            }
                            return FadeTransition(
                              opacity: anim,
                              child: AnimatedBuilder(
                                animation: anim,
                                child: child,
                                builder: (ctx, cWidget) => Transform.translate(
                                  offset: Offset(0, (1.0 - anim.value) * 16.0),
                                  child: cWidget,
                                ),
                              ),
                            );
                          },
                          child: showDraftBar
                              ? _SaveDraftOverlayCard(
                                  key: const ValueKey('credential_save_bar'),
                                  username: _pendingDraft?.username ?? '',
                                  saving: _savingDraft,
                                  savedConfirmed: _savedConfirmed,
                                  onSave: _saveDraft,
                                  onDismiss: _discardDraft,
                                )
                              : _AutofillOverlayCard(
                                  key: const ValueKey(
                                    'credential_autofill_bar',
                                  ),
                                  autoFilled: _autoFilled,
                                  candidates: _candidates,
                                  onSelectCredential: _fillCredential,
                                  onDismiss: () => setState(
                                    () => _dismissedAutofillBar = true,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One quiet line under the title: what happens next, and the way out.
class _AutoReadStatus extends StatelessWidget {
  const _AutoReadStatus({
    required this.state,
    required this.opening,
    required this.onManual,
  });

  final AutoRead state;
  final bool opening;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final running = state == AutoRead.running;
    final text = switch (state) {
      AutoRead.idle when opening => '正在打开官方登录页，登录后会自动读取',
      AutoRead.idle || AutoRead.notLoggedIn => '登录后会自动读取套餐和到期日',
      AutoRead.running => '正在读取订阅…',
      AutoRead.noSubscription => '没有读到付费订阅，请确认登录的是订阅所在账号',
      AutoRead.failed => '没能自动读取，可点「尝试读取」或手动填写',
    };
    return Row(
      children: [
        SizedBox.square(
          dimension: 14,
          child: running
              ? CircularProgressIndicator(
                  strokeWidth: 1.6,
                  color: c.textPrimary,
                )
              : Icon(Icons.sync_rounded, size: 14, color: c.textTertiary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: AnimatedSwitcher(
              duration: AppMotionV2.isReduced(context)
                  ? AppMotionV2.reduced
                  : AppMotionV2.base,
              layoutBuilder: (current, previous) => Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [...previous, ?current],
              ),
              child: Text(
                text,
                key: ValueKey(text),
                style: t.text.footnote.copyWith(color: c.textSecondary),
              ),
            ),
          ),
        ),
        TextButton(onPressed: onManual, child: const Text('手动填写')),
      ],
    );
  }
}

class _FloatingCard extends StatelessWidget {
  const _FloatingCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(16);
    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: radius,
        border: Border.all(color: c.borderDefault, width: 0.5),
        boxShadow: t.elevation.overlay,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      ),
    );
  }
}

class _MiniCapsuleButton extends StatelessWidget {
  const _MiniCapsuleButton({
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final bg = primary ? c.accent : c.bgSubtle;
    final fg = primary ? c.textOnAccent : c.textPrimary;
    final enabled = onPressed != null && !loading;

    return TactileScale(
      enabled: enabled,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1.0,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 34, minWidth: 58),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                child: Center(
                  child: loading
                      ? SizedBox.square(
                          dimension: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: fg,
                          ),
                        )
                      : Text(
                          label,
                          style: t.text.subhead.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SaveDraftOverlayCard extends StatelessWidget {
  const _SaveDraftOverlayCard({
    super.key,
    required this.username,
    required this.saving,
    required this.savedConfirmed,
    required this.onSave,
    required this.onDismiss,
  });

  final String username;
  final bool saving;
  final bool savedConfirmed;
  final VoidCallback onSave;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return _FloatingCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  savedConfirmed ? Icons.check_rounded : Icons.key_rounded,
                  size: 17,
                  color: savedConfirmed ? c.okFg : c.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      savedConfirmed ? '已保存到本机钥匙串' : '保存登录密码到本机钥匙串？',
                      style: t.text.callout.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '下次打开自动填入 · 仅保存在此设备',
                      style: t.text.footnote.copyWith(
                        fontSize: 12,
                        color: c.textSecondary,
                      ),
                    ),
                    if (username.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        username,
                        style: t.text.caption.copyWith(
                          fontSize: 11.5,
                          color: c.textTertiary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (savedConfirmed) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '✓ 已保存',
                    style: t.text.footnote.copyWith(
                      color: c.okFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (!savedConfirmed) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _MiniCapsuleButton(
                  label: '暂不',
                  onPressed: saving ? null : onDismiss,
                ),
                const SizedBox(width: 8),
                _MiniCapsuleButton(
                  label: '保存',
                  primary: true,
                  loading: saving,
                  onPressed: saving ? null : onSave,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AutofillOverlayCard extends StatelessWidget {
  const _AutofillOverlayCard({
    super.key,
    required this.autoFilled,
    required this.candidates,
    required this.onSelectCredential,
    required this.onDismiss,
  });

  final SavedCredentialMeta? autoFilled;
  final List<SavedCredentialMeta> candidates;
  final ValueChanged<SavedCredentialMeta> onSelectCredential;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final filled = autoFilled;
    final multiple = candidates.length > 1;
    final primaryCandidate = filled ?? candidates.firstOrNull;

    return _FloatingCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  filled != null
                      ? Icons.check_circle_outline_rounded
                      : Icons.key_rounded,
                  size: 17,
                  color: filled != null ? c.okFg : c.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      filled != null ? '已自动填入 ${filled.username}' : '使用已保存的账号',
                      style: t.text.callout.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      multiple
                          ? '本机钥匙串存有 ${candidates.length} 个账号，可点选切换'
                          : '${primaryCandidate?.username ?? ''} · ••••••••',
                      style: t.text.footnote.copyWith(
                        fontSize: 12,
                        color: c.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (filled == null && primaryCandidate != null && !multiple) ...[
                const SizedBox(width: 8),
                _MiniCapsuleButton(
                  label: '一键填充',
                  primary: true,
                  onPressed: () => onSelectCredential(primaryCandidate),
                ),
              ],
              IconButton(
                tooltip: '关闭',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: c.textTertiary,
                ),
                onPressed: onDismiss,
              ),
            ],
          ),
          if (multiple) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final cred in candidates)
                  TactileScale(
                    child: Material(
                      color: filled?.id == cred.id ? c.accent : c.bgSubtle,
                      borderRadius: BorderRadius.circular(999),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onSelectCredential(cred),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          child: Text(
                            cred.username,
                            style: t.text.caption.copyWith(
                              fontSize: 12,
                              color: filled?.id == cred.id
                                  ? c.textOnAccent
                                  : c.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
