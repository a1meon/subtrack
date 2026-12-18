import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/deep_link_bridge.dart';
import '../../../app/di.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/credential_vault.dart';
import '../../../domain/entities/login_spec.dart';
import '../../../domain/entities/platform.dart';
import '../../../reader/login_autofill_bridge.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../../shared/widgets/toast.dart';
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

/// ② 内嵌网页登录 (V2.1 Editorial & Frameless Craft):
/// - Single-layer editorial top bar (`bgCanvas` + `borderHairline` + fine
///   `1.5px` bounded progress line): high-sensitivity `‹ 返回` left,
///   two-line platform title & muted monochrome lock + host centre, compact
///   capsule CTA (`完成` / `已登录，读取`) right.
/// - Full-bleed WebView below in `Expanded(child: ClipRect(...))` with zero
///   persistent privacy strips or double bars.
/// - Floating `bgSurface` + `elevation.overlay` cards for Keychain save,
///   autofill confirmation/switcher, and third-party OAuth guidance.
/// - Never applies `Clip.antiAlias` / `BackdropFilter` over the native WebView.
class LoginView extends ConsumerStatefulWidget {
  const LoginView({
    super.key,
    required this.platform,
    required this.spec,
    required this.onCancel,
    required this.onLoggedIn,
    required this.onRelogin,
    required this.onManual,
    this.accountId,
    this.autofillBridge,
    this.detectDelay = const Duration(milliseconds: 900),
  });

  final Platform platform;
  final LoginSpec spec;
  final VoidCallback onCancel;

  /// Login detected by the rule, or confirmed with「完成」/「已登录，读取」.
  final VoidCallback onLoggedIn;
  final VoidCallback onRelogin;
  final VoidCallback onManual;

  /// Current account id for prioritizing same-account credentials.
  final String? accountId;

  /// Optional bridge override for deterministic widget tests.
  final LoginAutofillBridge? autofillBridge;

  /// How long the logged-in hint shows before reading starts.
  final Duration detectDelay;

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView>
    with SingleTickerProviderStateMixin {
  late Uri _url = widget.spec.loginUrl;
  bool _loggedIn = false;
  bool _cancelled = false;
  Timer? _timer;
  Timer? _saveFadeTimer;

  late final AnimationController _progressCtrl;
  bool _showProgress = true;

  late final LoginAutofillBridge _bridge;
  late final bool _ownsBridge;
  StreamSubscription<LoginAutofillEvent>? _eventSub;

  String? _blockedProviderHost;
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
    _timer?.cancel();
    _saveFadeTimer?.cancel();
    widget.onCancel();
    if (_ownsBridge) {
      unawaited(_bridge.dispose().catchError((Object _) {}));
    }
  }

  @override
  void dispose() {
    _cancelled = true;
    _timer?.cancel();
    _saveFadeTimer?.cancel();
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
        setState(() => _blockedProviderHost = providerHost);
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
        _scheduleContinue();
      case CredentialSavedEvent(:final credential):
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
        _scheduleContinue();
    }
  }

  /// Starts reading [LoginView.detectDelay] after login was detected, but
  /// never while the save bar waits for an answer: leaving the page discards
  /// the draft, so continuing on its own would take the choice away.
  void _scheduleContinue() {
    _timer?.cancel();
    if (_cancelled || !_loggedIn || _awaitingDraftDecision) return;
    _timer = Timer(widget.detectDelay, () {
      if (!_cancelled && mounted) widget.onLoggedIn();
    });
  }

  void _onUrl(Uri url) {
    if (_cancelled || !mounted || _loggedIn) return;
    _finishProgress();
    _bridge.handleUrlChanged(url);
    setState(() => _url = url);
    if (widget.spec.isLoggedIn(url)) {
      setState(() => _loggedIn = true);
      _scheduleContinue();
    }
  }

  /// Stages a submitted login for the save bar, unless it is exactly the
  /// saved login that was just filled in (nothing new to save).
  Future<void> _onCredentialSubmitted(
    String origin,
    String username,
    String password,
  ) async {
    if (_cancelled) return;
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
      _scheduleContinue();
    }
  }

  void _discardDraft() {
    if (_cancelled) return;
    _bridge.clearPendingDraft();
    setState(() {
      _pendingDraft = null;
      _savedConfirmed = false;
    });
    _scheduleContinue();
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

    // While the save bar waits after login, tapping the right capsule continues.
    final canFinish = !_loggedIn || _awaitingDraftDecision;

    final showDraftBar = _pendingDraft != null || _savedConfirmed;
    final showAutofillBar =
        !showDraftBar &&
        !_dismissedAutofillBar &&
        (_autoFilled != null || _candidates.isNotEmpty);

    final Widget? topOverlay = _buildTopOverlay(
      context,
      thirdParty: thirdParty,
      offSite: offSite,
    );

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
                      _FinishCapsuleButton(
                        key: const ValueKey('login_view_finish_button'),
                        loggedIn: _loggedIn,
                        enabled: canFinish,
                        onPressed: canFinish ? widget.onLoggedIn : null,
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
                    onViewCreated: (id) {
                      _bridge.attachView(id);
                      _finishProgress();
                    },
                    onBlockedThirdPartyAuth:
                        _bridge.handleBlockedThirdPartyAuth,
                    onLoginFormDetected: (origin, hasPwd) => unawaited(
                      _bridge.handleLoginFormDetected(origin, hasPwd),
                    ),
                    onCredentialSubmitted: (origin, user, pwd) =>
                        unawaited(_onCredentialSubmitted(origin, user, pwd)),
                  ),
                ),
                if (topOverlay != null)
                  Positioned(
                    top: 12,
                    left: 16,
                    right: 16,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: topOverlay,
                      ),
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

  Widget? _buildTopOverlay(
    BuildContext context, {
    required bool thirdParty,
    required bool offSite,
  }) {
    final t = context.tokens;
    final c = t.colors;

    if (_loggedIn) {
      return _FloatingCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: c.okFg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _awaitingDraftDecision ? '已登录，选择是否保存密码后继续读取' : '已登录，正在读取…',
                style: t.text.footnote.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (thirdParty) {
      final isGoogle = _url.host.toLowerCase().contains('google');
      final homepageUri = widget.platform.homepageUrl != null
          ? Uri.tryParse(widget.platform.homepageUrl!)
          : null;
      return _FloatingCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: c.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isGoogle
                        ? '暂不支持内嵌 Google 登录，请直接用邮箱登录'
                        : '暂不支持内嵌第三方登录，请直接用邮箱登录',
                    style: t.text.footnote.copyWith(
                      color: c.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 6,
              children: [
                if (homepageUri != null)
                  _MiniCapsuleButton(
                    label: '浏览器打开官网',
                    onPressed: () => unawaited(
                      DeepLinkBridge.openExternalBrowserUrl(homepageUri),
                    ),
                  ),
                _MiniCapsuleButton(label: '手动填写', onPressed: widget.onManual),
                _MiniCapsuleButton(
                  label: '重新登录',
                  primary: true,
                  onPressed: widget.onRelogin,
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (_blockedProviderHost != null) {
      final isGoogle = _blockedProviderHost!.toLowerCase().contains('google');
      final homepageUri = widget.platform.homepageUrl != null
          ? Uri.tryParse(widget.platform.homepageUrl!)
          : null;
      return _FloatingCard(
        key: const ValueKey('blocked_oauth_banner'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: c.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isGoogle
                        ? '暂不支持内嵌 Google 登录，请直接用邮箱登录'
                        : '暂不支持内嵌第三方登录，请直接用邮箱登录',
                    style: t.text.footnote.copyWith(
                      color: c.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: '关闭提示',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 15,
                    color: c.textTertiary,
                  ),
                  onPressed: () => setState(() => _blockedProviderHost = null),
                ),
              ],
            ),
            if (homepageUri != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _MiniCapsuleButton(
                  label: '浏览器打开官网',
                  onPressed: () => unawaited(
                    DeepLinkBridge.openExternalBrowserUrl(homepageUri),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (offSite) {
      return _FloatingCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline_rounded, size: 15, color: c.warningFg),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '你已离开 ${widget.platform.name} 官方页面',
                style: t.text.footnote.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return null;
  }
}

class _FinishCapsuleButton extends StatelessWidget {
  const _FinishCapsuleButton({
    super.key,
    required this.loggedIn,
    required this.enabled,
    required this.onPressed,
  });

  final bool loggedIn;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final bg = loggedIn ? c.accent : c.bgSubtle;
    final fg = loggedIn ? c.textOnAccent : c.textPrimary;
    final label = loggedIn ? '已登录，读取' : '完成';

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Center(
        child: TactileScale(
          enabled: enabled,
          child: Opacity(
            opacity: enabled ? 1.0 : 0.45,
            child: Material(
              color: bg,
              borderRadius: BorderRadius.circular(999),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled ? onPressed : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Text(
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

class _FloatingCard extends StatelessWidget {
  const _FloatingCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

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
        child: Padding(padding: padding, child: child),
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
