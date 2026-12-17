import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../data/repositories/sync_auth_exception.dart';
import '../../../shared/widgets/app_banner.dart';
import '../../../shared/widgets/toast.dart';
import '../sync_error_copy.dart';
import '../sync_validation.dart';
import 'otp_login_form.dart';

const _defaultResendCooldownSeconds = 60;

/// Stateful controller-widget for the email OTP login flow (F6).
///
/// Manages input controllers, focus transfer, 60s resend cooldown, and
/// [SyncAuthException] presentation, delegating layout to [OtpLoginForm].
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
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _emailFocus.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  /// Updates [_resendSeconds] and (re)starts [_cooldownTimer] without calling
  /// [setState] itself. Callers must invoke this inside an enclosing
  /// [setState] so all state changes commit in a single frame.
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
    final emailError = validateSyncEmail(_emailController.text);
    if (emailError != null) {
      setState(() {
        _clearErrors();
        _emailError = emailError;
      });
      return;
    }
    final email = normalizeSyncEmail(_emailController.text);
    setState(() {
      _clearErrors();
      _sendingCode = true;
    });
    try {
      await ref.read(syncServiceProvider).sendOtp(email);
      if (!mounted) return;
      setState(() {
        _sendingCode = false;
        _codeSent = true;
        _codeController.clear();
        _beginCooldownInState(_defaultResendCooldownSeconds);
      });
      _codeFocus.requestFocus();
      showToast(context, '验证码已发送至 $email');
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
    final emailError = validateSyncEmail(_emailController.text);
    if (emailError != null) {
      setState(() {
        _clearErrors();
        _codeSent = false;
        _emailError = emailError;
      });
      return;
    }
    final codeError = validateOtpCode(_codeController.text);
    if (codeError != null) {
      setState(() {
        _clearErrors();
        _codeError = codeError;
      });
      return;
    }
    final email = normalizeSyncEmail(_emailController.text);
    final code = normalizeOtpCode(_codeController.text);
    setState(() {
      _clearErrors();
      _verifyingCode = true;
    });
    try {
      await ref.read(syncServiceProvider).verifyOtp(email, code);
      if (!mounted) return;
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

  void _changeEmail() {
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
  Widget build(BuildContext context) => OtpLoginForm(
    emailController: _emailController,
    codeController: _codeController,
    emailFocusNode: _emailFocus,
    codeFocusNode: _codeFocus,
    codeSent: _codeSent,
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
