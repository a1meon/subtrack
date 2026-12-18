import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/credential_vault.dart';
import '../../../domain/entities/login_spec.dart';
import '../../../domain/entities/platform.dart';
import '../../../reader/login_autofill_bridge.dart';
import '../../../shared/widgets/app_button.dart';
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

/// ② 内嵌网页登录 (V2):
/// - Own top bar (取消 · 🔒 domain · 完成), privacy / warning strip.
/// - Connects [LoginAutofillBridge] to [SessionWebView] native callbacks:
///   - Blocked third-party OAuth guidance glass banner.
///   - Bottom frosted-glass autofill bar (`已自动填入 <username>`, multi-account
///     credential switcher, and Keychain save confirmation with "✓ 已保存" state).
/// - Never applies `Clip.antiAlias` around the native PlatformView.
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

  /// Login detected by the rule, or confirmed with「完成」.
  final VoidCallback onLoggedIn;
  final VoidCallback onRelogin;
  final VoidCallback onManual;

  /// Current account id for prioritizing same-account credentials.
  final String? accountId;

  /// Optional bridge override for deterministic widget tests.
  final LoginAutofillBridge? autofillBridge;

  /// How long the green "已登录" bar shows before reading starts.
  final Duration detectDelay;

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  late Uri _url = widget.spec.loginUrl;
  bool _loggedIn = false;
  Timer? _timer;
  Timer? _saveFadeTimer;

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

  @override
  void dispose() {
    _timer?.cancel();
    _saveFadeTimer?.cancel();
    unawaited(_eventSub?.cancel());
    if (_ownsBridge) {
      unawaited(_bridge.dispose());
    }
    super.dispose();
  }

  void _onAutofillEvent(LoginAutofillEvent event) {
    if (!mounted) return;
    switch (event) {
      case BlockedThirdPartyAuthEvent(:final providerHost):
        setState(() => _blockedProviderHost = providerHost);
      case LoginFormCredentialsEvent(:final credentials):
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
          if (!mounted) return;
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
    if (!_loggedIn || _awaitingDraftDecision) return;
    _timer = Timer(widget.detectDelay, widget.onLoggedIn);
  }

  void _onUrl(Uri url) {
    if (!mounted || _loggedIn) return;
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
    final filled = _autoFilled;
    final canonical = normalizeCanonicalOrigin(origin);
    if (filled != null &&
        canonical != null &&
        filled.username == username.trim()) {
      try {
        final saved = await ref
            .read(credentialVaultProvider)
            .readById(filled.id, expectedOrigin: canonical);
        if (saved?.password == password) return;
      } on Object {
        // Keychain unreadable: ask as usual.
      }
    }
    await _bridge.handleCredentialSubmitted(origin, username, password);
  }

  Future<void> _saveDraft() async {
    if (_savingDraft || _pendingDraft == null) return;
    setState(() => _savingDraft = true);
    final saved = await _bridge.commitPendingDraft();
    if (!mounted) return;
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
    _bridge.clearPendingDraft();
    setState(() {
      _pendingDraft = null;
      _savedConfirmed = false;
    });
    _scheduleContinue();
  }

  Future<void> _fillCredential(SavedCredentialMeta cred) async {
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

    final barColor = offSite ? c.warningBg : c.bgSurface;
    final label = t.text.body;
    // While the save bar waits after login,「完成」continues without saving.
    final canFinish = !_loggedIn || _awaitingDraftDecision;

    final showDraftBar = _pendingDraft != null || _savedConfirmed;
    final showAutofillBar =
        !showDraftBar &&
        !_dismissedAutofillBar &&
        (_autoFilled != null || _candidates.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: EdgeInsets.symmetric(horizontal: t.space.s2),
          decoration: BoxDecoration(
            color: barColor,
            border: Border(bottom: BorderSide(color: c.borderHairline)),
          ),
          child: Row(
            children: [
              TextButton(
                onPressed: widget.onCancel,
                child: Text('取消', style: label.copyWith(color: c.textPrimary)),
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
                onPressed: canFinish ? widget.onLoggedIn : null,
                child: Text(
                  '完成',
                  style: label.copyWith(
                    fontWeight: FontWeight.w600,
                    color: canFinish ? c.accent : c.textTertiary,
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
            text: _awaitingDraftDecision ? '已登录，选择是否保存密码后继续读取' : '已登录，正在读取…',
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
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: buildWebView(
                  context,
                  widget.spec,
                  _onUrl,
                  onViewCreated: _bridge.attachView,
                  onBlockedThirdPartyAuth: _bridge.handleBlockedThirdPartyAuth,
                  onLoginFormDetected: (origin, hasPwd) => unawaited(
                    _bridge.handleLoginFormDetected(origin, hasPwd),
                  ),
                  onCredentialSubmitted: (origin, user, pwd) =>
                      unawaited(_onCredentialSubmitted(origin, user, pwd)),
                ),
              ),
              if (_blockedProviderHost != null)
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: _GlassBanner(
                        key: const ValueKey('blocked_oauth_banner'),
                        reduced: reduced,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: c.warningFg,
                            ),
                            SizedBox(width: t.space.s2),
                            Expanded(
                              child: Text(
                                '内嵌网页暂不支持 $_blockedProviderHost 快捷登录，请改用页面上的「邮箱 + 密码」或「邮箱验证码」直接登录。',
                                style: t.text.footnote.copyWith(
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: '关闭提示',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 24,
                                minHeight: 24,
                              ),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: c.textTertiary,
                              ),
                              onPressed: () =>
                                  setState(() => _blockedProviderHost = null),
                            ),
                          ],
                        ),
                      ),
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
                            return FadeTransition(opacity: anim, child: child);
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
                            ? _SaveDraftGlassBar(
                                key: const ValueKey('credential_save_bar'),
                                username: _pendingDraft?.username ?? '',
                                saving: _savingDraft,
                                savedConfirmed: _savedConfirmed,
                                reduced: reduced,
                                onSave: _saveDraft,
                                onDismiss: _discardDraft,
                              )
                            : _AutofillGlassBar(
                                key: const ValueKey('credential_autofill_bar'),
                                autoFilled: _autoFilled,
                                candidates: _candidates,
                                reduced: reduced,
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
      ],
    );
  }
}

class _GlassBanner extends StatelessWidget {
  const _GlassBanner({super.key, required this.child, required this.reduced});

  final Widget child;
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(14);
    final inner = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: c.bgElevated,
        borderRadius: radius,
        border: Border.all(color: c.borderDefault),
      ),
      child: child,
    );
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: t.elevation.overlay,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: reduced
              ? inner
              : BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: inner,
                ),
        ),
      ),
    );
  }
}

class _SaveDraftGlassBar extends StatelessWidget {
  const _SaveDraftGlassBar({
    super.key,
    required this.username,
    required this.saving,
    required this.savedConfirmed,
    required this.reduced,
    required this.onSave,
    required this.onDismiss,
  });

  final String username;
  final bool saving;
  final bool savedConfirmed;
  final bool reduced;
  final VoidCallback onSave;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return _GlassBanner(
      reduced: reduced,
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: c.bgSubtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: c.borderHairline),
            ),
            child: Icon(
              savedConfirmed ? Icons.check_rounded : Icons.key_rounded,
              size: 16,
              color: savedConfirmed ? c.okFg : c.textPrimary,
            ),
          ),
          SizedBox(width: t.space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  savedConfirmed ? '已保存到本机钥匙串' : '保存账号密码到本机钥匙串？',
                  style: t.text.footnote.copyWith(
                    fontWeight: FontWeight.w500,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  username.isEmpty
                      ? '下次打开自动填入，仅存本机加密存储，不上云'
                      : '$username · 仅存本机加密存储，不上云',
                  style: t.text.caption.copyWith(
                    fontSize: 11,
                    color: c.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(width: t.space.s2),
          if (savedConfirmed)
            Text(
              '✓ 已保存',
              style: t.text.footnote.copyWith(
                color: c.okFg,
                fontWeight: FontWeight.w600,
              ),
            )
          else ...[
            AppButton(
              label: '暂不',
              variant: AppButtonVariant.text,
              onPressed: saving ? null : onDismiss,
            ),
            const SizedBox(width: 4),
            AppButton.primary(
              label: '保存',
              loading: saving,
              onPressed: saving ? null : onSave,
            ),
          ],
        ],
      ),
    );
  }
}

class _AutofillGlassBar extends StatelessWidget {
  const _AutofillGlassBar({
    super.key,
    required this.autoFilled,
    required this.candidates,
    required this.reduced,
    required this.onSelectCredential,
    required this.onDismiss,
  });

  final SavedCredentialMeta? autoFilled;
  final List<SavedCredentialMeta> candidates;
  final bool reduced;
  final ValueChanged<SavedCredentialMeta> onSelectCredential;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final filled = autoFilled;
    final multiple = candidates.length > 1;
    final primaryCandidate = filled ?? candidates.firstOrNull;

    return _GlassBanner(
      reduced: reduced,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: c.borderHairline),
                ),
                child: Icon(
                  filled != null
                      ? Icons.check_circle_outline
                      : Icons.key_rounded,
                  size: 16,
                  color: filled != null ? c.okFg : c.textPrimary,
                ),
              ),
              SizedBox(width: t.space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      filled != null ? '已自动填入 ${filled.username}' : '使用已保存的账号',
                      style: t.text.footnote.copyWith(
                        fontWeight: FontWeight.w500,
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
                      style: t.text.caption.copyWith(
                        fontSize: 11,
                        color: c.textTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (filled == null && primaryCandidate != null && !multiple) ...[
                SizedBox(width: t.space.s2),
                AppButton.primary(
                  label: '一键填充',
                  onPressed: () => onSelectCredential(primaryCandidate),
                ),
              ],
              IconButton(
                tooltip: '关闭',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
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
            SizedBox(height: t.space.s2),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final cred in candidates)
                  TactileScale(
                    child: Material(
                      color: filled?.id == cred.id ? c.accent : c.bgSubtle,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: filled?.id == cred.id
                              ? Colors.transparent
                              : c.borderDefault,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onSelectCredential(cred),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            cred.username,
                            style: t.text.caption.copyWith(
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
