import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/login_relay.dart';
import '../../../app/sync_recovery.dart';
import '../../../data/remote/auth_callback_link.dart';
import '../../../data/repositories/sync_auth_exception.dart';
import '../../../shared/widgets/app_banner.dart';
import '../../../shared/widgets/toast.dart';
import '../sync_error_copy.dart';
import '../sync_validation.dart';
import 'otp_login_form.dart';

const _defaultResendCooldownSeconds = 60;

/// Stateful controller-widget for the email OTP / confirmation-link login flow.
class OtpLoginSection extends ConsumerStatefulWidget {
  const OtpLoginSection({super.key});

  @override
  ConsumerState<OtpLoginSection> createState() => _OtpLoginSectionState();
}

class _OtpLoginSectionState extends ConsumerState<OtpLoginSection> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _emailFocus = FocusNode(debugLabel: 'sync_email');
  final _codeFocus = FocusNode(debugLabel: 'sync_otp');

  Timer? _cooldownTimer;
  int _resendSeconds = 0;
  bool _codeSent = false;
  bool _sendingCode = false;
  bool _verifyingCode = false;

  String? _emailError;
  String? _codeError;
  String? _bannerMessage;
  BannerTone _bannerTone = BannerTone.danger;
  String? _retryLabel;
  VoidCallback? _onRetry;

  @override
  void initState() {
    super.initState();
    final failed = ref.read(authLinkFailureProvider);
    if (failed != null) _showLinkFailure(failed);
    // Back on the page while the email is still waiting to be opened.
    final waiting = ref.read(loginRelayProvider)?.email;
    if (failed == null && waiting != null) {
      _emailController.text = waiting;
      _codeSent = true;
    }
  }

  /// A Sign in link opened the app but could not sign in.
  void _showLinkFailure(SyncAuthErrorKind kind) {
    _clearErrors();
    _verifyingCode = false;
    if (kind == SyncAuthErrorKind.invalidOrExpiredOtp ||
        kind == SyncAuthErrorKind.unknown) {
      _bannerMessage = '这个登录链接已失效或已被用过。请重新发送，并只点最新一封邮件里的链接。';
      _bannerTone = BannerTone.warning;
      // Allow a new email at once; the server still limits the rate.
      _beginCooldownInState(0);
    } else {
      final shown = describeSyncAuthError(SyncAuthException(kind));
      _bannerMessage = shown.message;
      _bannerTone = shown.tone;
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _emailFocus.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _beginCooldownInState(int seconds) {
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    if (seconds <= 0) {
      _resendSeconds = 0;
      return;
    }
    _resendSeconds = seconds;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        _cooldownTimer = null;
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  void _clearErrors() {
    _emailError = null;
    _codeError = null;
    _bannerMessage = null;
    _retryLabel = null;
    _onRetry = null;
  }

  void _applyAuthError(SyncAuthException error, {required bool isVerify}) {
    final presentation = describeSyncAuthError(error);
    if (error.kind == SyncAuthErrorKind.invalidEmail) {
      _codeSent = false;
      _emailError = presentation.message;
      return;
    }
    if (error.kind == SyncAuthErrorKind.invalidOrExpiredOtp && isVerify) {
      _codeError = presentation.message;
      return;
    }
    if (error.kind == SyncAuthErrorKind.rateLimited) {
      final retrySeconds = error.retryAfter?.inSeconds ?? 0;
      if (retrySeconds > _resendSeconds) {
        _beginCooldownInState(retrySeconds);
      }
    }
    _bannerMessage = presentation.message;
    _bannerTone = presentation.tone;
    _retryLabel = presentation.retryable ? '重试' : null;
    _onRetry = presentation.retryable
        ? (isVerify ? _verifyOtp : _sendOtp)
        : null;
  }

  Future<void> _sendOtp() async {
    if (_sendingCode || _verifyingCode) return;
    final rawEmail = _emailController.text.trim();
    // Allow pasting a confirmation link directly into step 1 as well.
    if (looksLikeAuthCallbackLink(rawEmail)) {
      await _completeWithLink(rawEmail);
      return;
    }
    final emailError = validateSyncEmail(rawEmail);
    if (emailError != null) {
      setState(() {
        _clearErrors();
        _emailError = emailError;
      });
      return;
    }
    final email = normalizeSyncEmail(rawEmail);
    setState(() {
      _clearErrors();
      _sendingCode = true;
    });
    try {
      final relay = ref.read(loginRelayProvider.notifier);
      await ref.read(syncServiceProvider).sendOtp(email);
      relay.start(email);
      if (!mounted) return;
      setState(() {
        _sendingCode = false;
        _codeSent = true;
        _codeController.clear();
        _beginCooldownInState(_defaultResendCooldownSeconds);
      });
      _codeFocus.requestFocus();
      showToast(context, '登录邮件已发送至 $email');
    } on SyncAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _sendingCode = false;
        _applyAuthError(e, isVerify: false);
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _sendingCode = false;
        _applyAuthError(
          const SyncAuthException(SyncAuthErrorKind.unknown),
          isVerify: false,
        );
      });
    }
  }

  Future<void> _verifyOtp() async {
    if (_sendingCode || _verifyingCode) return;
    final rawCode = _codeController.text.trim();
    if (looksLikeAuthCallbackLink(rawCode)) {
      await _completeWithLink(rawCode);
      return;
    }
    final emailError = validateSyncEmail(_emailController.text);
    if (emailError != null) {
      setState(() {
        _clearErrors();
        _codeSent = false;
        _emailError = emailError;
      });
      return;
    }
    final codeError = validateOtpCode(rawCode);
    if (codeError != null) {
      setState(() {
        _clearErrors();
        _codeError = codeError;
      });
      return;
    }
    final email = normalizeSyncEmail(_emailController.text);
    final code = normalizeOtpCode(rawCode);
    setState(() {
      _clearErrors();
      _verifyingCode = true;
    });
    try {
      await ref.read(syncServiceProvider).verifyOtp(email, code);
      if (!mounted) return;
      _onSignedInSuccess();
    } on SyncAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _verifyingCode = false;
        _applyAuthError(e, isVerify: true);
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _verifyingCode = false;
        _applyAuthError(
          const SyncAuthException(SyncAuthErrorKind.unknown),
          isVerify: true,
        );
      });
    }
  }

  Future<void> _pasteAndVerifyLink() async {
    if (_sendingCode || _verifyingCode) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      showToast(context, '剪贴板为空');
      return;
    }
    if (looksLikeAuthCallbackLink(text)) {
      _codeController.text = text;
      await _completeWithLink(text);
      return;
    }
    if (_codeSent && RegExp(r'^\d{6,10}$').hasMatch(normalizeOtpCode(text))) {
      _codeController.text = normalizeOtpCode(text);
      await _verifyOtp();
      return;
    }
    setState(() {
      _clearErrors();
      if (_codeSent) {
        _codeError = '剪贴板内容不是有效的确认链接';
      } else {
        _bannerMessage = '剪贴板内容不是有效的确认链接';
        _bannerTone = BannerTone.warning;
      }
    });
  }

  Future<void> _completeWithLink(String rawUrl) async {
    final parsed = parseAuthCallbackLink(rawUrl);
    if (parsed == null || parsed.hasError || !parsed.hasAuthPayload) {
      setState(() {
        _clearErrors();
        if (_codeSent) {
          _codeError = '确认链接无效或已过期';
        } else {
          _bannerMessage = '确认链接无效或已过期';
          _bannerTone = BannerTone.danger;
        }
      });
      return;
    }
    final typedEmail = _emailController.text.trim();
    final email = validateSyncEmail(typedEmail) == null
        ? normalizeSyncEmail(typedEmail)
        : null;
    setState(() {
      _clearErrors();
      _verifyingCode = true;
    });
    try {
      await ref
          .read(syncServiceProvider)
          .completeAuthCallback(rawUrl, email: email);
      if (!mounted) return;
      _onSignedInSuccess();
    } on SyncAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _verifyingCode = false;
        _applyAuthError(e, isVerify: true);
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _verifyingCode = false;
        _applyAuthError(
          const SyncAuthException(SyncAuthErrorKind.unknown),
          isVerify: true,
        );
      });
    }
  }

  void _onSignedInSuccess() {
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    setState(() {
      _resendSeconds = 0;
      _codeSent = false;
      _verifyingCode = false;
      _codeController.clear();
      _clearErrors();
    });
    showToast(context, '已开启云同步');
  }

  void _changeEmail() {
    ref.read(loginRelayProvider.notifier).stop();
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    setState(() {
      _resendSeconds = 0;
      _codeSent = false;
      _codeController.clear();
      _clearErrors();
    });
    _emailFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authLinkFailureProvider, (_, failed) {
      if (failed != null) setState(() => _showLinkFailure(failed));
    });
    return _form();
  }

  Widget _form() => OtpLoginForm(
    emailController: _emailController,
    codeController: _codeController,
    emailFocusNode: _emailFocus,
    codeFocusNode: _codeFocus,
    codeSent: _codeSent,
    waitingNumber: ref.watch(loginRelayProvider)?.number,
    sendingCode: _sendingCode,
    verifyingCode: _verifyingCode,
    resendSecondsRemaining: _resendSeconds,
    emailError: _emailError,
    codeError: _codeError,
    bannerMessage: _bannerMessage,
    bannerTone: _bannerTone,
    retryLabel: _retryLabel,
    onRetry: _onRetry,
    onSendCode: _sendOtp,
    onVerifyCode: _verifyOtp,
    onPasteLink: _pasteAndVerifyLink,
    onChangeEmail: _changeEmail,
    onEmailChanged: (_) {
      if (_emailError != null || _bannerMessage != null) {
        setState(_clearErrors);
      }
    },
    onCodeChanged: (_) {
      if (_codeError != null || _bannerMessage != null) {
        setState(_clearErrors);
      }
    },
  );
}
