import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_banner.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';

/// Email + 6-digit OTP login form (docs/design/04 §7, F6).
///
/// Pure presentation widget: caller owns controllers, error messages, cooldown
/// countdown, and async submission callbacks.
class OtpLoginForm extends StatelessWidget {
  const OtpLoginForm({
    super.key,
    required this.emailController,
    required this.codeController,
    required this.codeSent,
    required this.sendingCode,
    required this.verifyingCode,
    required this.resendSecondsRemaining,
    required this.onSendCode,
    required this.onVerifyCode,
    required this.onChangeEmail,
    this.emailFocusNode,
    this.codeFocusNode,
    this.emailError,
    this.codeError,
    this.bannerMessage,
    this.bannerTone = BannerTone.danger,
    this.retryLabel,
    this.onRetry,
    this.onEmailChanged,
    this.onCodeChanged,
    this.enabled = true,
  });

  final TextEditingController emailController;
  final TextEditingController codeController;
  final FocusNode? emailFocusNode;
  final FocusNode? codeFocusNode;
  final bool codeSent;
  final bool sendingCode;
  final bool verifyingCode;
  final int resendSecondsRemaining;
  final String? emailError;
  final String? codeError;
  final String? bannerMessage;
  final BannerTone bannerTone;
  final String? retryLabel;
  final VoidCallback? onRetry;
  final VoidCallback onSendCode;
  final VoidCallback onVerifyCode;
  final VoidCallback onChangeEmail;
  final ValueChanged<String>? onEmailChanged;
  final ValueChanged<String>? onCodeChanged;
  final bool enabled;

  bool get _busy => sendingCode || verifyingCode;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final padding = t.isDesktop ? t.space.s5 : t.space.s4;
    final canSend = enabled && !_busy;
    final canResend = enabled && !_busy && resendSecondsRemaining <= 0;

    return AppCard(
      padding: EdgeInsets.all(padding),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(codeSent ? '输入邮箱验证码' : '邮箱验证码登录', style: t.text.headline),
            SizedBox(height: t.space.s1),
            Text(
              codeSent
                  ? '我们已向 ${emailController.text.trim()} 发送 6 位验证码，请在下方输入。'
                  : '使用邮箱接收 6 位一次性验证码，无需设置密码。',
              style: t.text.subhead.copyWith(color: c.textSecondary),
            ),
            if (bannerMessage != null) ...[
              SizedBox(height: t.space.s3),
              AppBanner(
                tone: bannerTone,
                message: bannerMessage!,
                actionLabel: retryLabel,
                onAction: _busy ? null : onRetry,
              ),
            ],
            SizedBox(height: t.space.s4),
            if (!codeSent) ...[
              _EmailStep(
                controller: emailController,
                focusNode: emailFocusNode,
                error: emailError,
                enabled: canSend,
                sending: sendingCode,
                onChanged: onEmailChanged,
                onSubmit: canSend ? onSendCode : null,
              ),
            ] else ...[
              _OtpStep(
                email: emailController.text.trim(),
                codeController: codeController,
                codeFocusNode: codeFocusNode,
                codeError: codeError,
                enabled: enabled && !_busy,
                verifying: verifyingCode,
                sending: sendingCode,
                canResend: canResend,
                resendSecondsRemaining: resendSecondsRemaining,
                onCodeChanged: onCodeChanged,
                onVerify: enabled && !_busy ? onVerifyCode : null,
                onResend: canResend ? onSendCode : null,
                onChangeEmail: enabled && !_busy ? onChangeEmail : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmailStep extends StatelessWidget {
  const _EmailStep({
    required this.controller,
    required this.focusNode,
    required this.error,
    required this.enabled,
    required this.sending,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? error;
  final bool enabled;
  final bool sending;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '邮箱地址',
          style: t.text.footnote.copyWith(
            color: t.colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: t.space.s2),
        Semantics(
          textField: true,
          label: '邮箱地址',
          child: TextField(
            key: const ValueKey('sync_email_field'),
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            enableSuggestions: false,
            style: t.text.body,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmit?.call(),
            decoration: const InputDecoration(
              hintText: 'name@example.com',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 18),
            ),
          ),
        ),
        if (error != null) ...[
          SizedBox(height: t.space.s2),
          _InlineFieldError(error!),
        ],
        SizedBox(height: t.space.s4),
        Align(
          alignment: t.isDesktop
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.center,
          child: AppButton.primary(
            key: const ValueKey('sync_send_otp_button'),
            label: '发送验证码',
            loading: sending,
            large: !t.isDesktop,
            expand: !t.isDesktop,
            onPressed: onSubmit,
          ),
        ),
      ],
    );
  }
}

class _OtpStep extends StatelessWidget {
  const _OtpStep({
    required this.email,
    required this.codeController,
    required this.codeFocusNode,
    required this.codeError,
    required this.enabled,
    required this.verifying,
    required this.sending,
    required this.canResend,
    required this.resendSecondsRemaining,
    required this.onCodeChanged,
    required this.onVerify,
    required this.onResend,
    required this.onChangeEmail,
  });

  final String email;
  final TextEditingController codeController;
  final FocusNode? codeFocusNode;
  final String? codeError;
  final bool enabled;
  final bool verifying;
  final bool sending;
  final bool canResend;
  final int resendSecondsRemaining;
  final ValueChanged<String>? onCodeChanged;
  final VoidCallback? onVerify;
  final VoidCallback? onResend;
  final VoidCallback? onChangeEmail;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final resendLabel = resendSecondsRemaining > 0
        ? '$resendSecondsRemaining 秒后可重发'
        : '重新发送验证码';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: t.space.s2,
          runSpacing: t.space.s1,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.mail_outline_rounded, size: 16, color: c.accent),
                SizedBox(width: t.space.s1 + 2),
                Flexible(
                  child: Text(
                    email,
                    style: t.text.subhead.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            AppButton(
              key: const ValueKey('sync_change_email_button'),
              label: '更换邮箱',
              variant: AppButtonVariant.text,
              onPressed: onChangeEmail,
            ),
          ],
        ),
        SizedBox(height: t.space.s3),
        Text(
          '6 位验证码',
          style: t.text.footnote.copyWith(
            color: c.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: t.space.s2),
        Semantics(
          textField: true,
          label: '6 位验证码',
          child: TextField(
            key: const ValueKey('sync_otp_field'),
            controller: codeController,
            focusNode: codeFocusNode,
            enabled: enabled,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: t.text.title2.copyWith(
              letterSpacing: 6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            onChanged: onCodeChanged,
            onSubmitted: (_) => onVerify?.call(),
            decoration: const InputDecoration(
              hintText: '000000',
              prefixIcon: Icon(Icons.pin_outlined, size: 18),
            ),
          ),
        ),
        if (codeError != null) ...[
          SizedBox(height: t.space.s2),
          _InlineFieldError(codeError!),
        ],
        SizedBox(height: t.space.s4),
        if (t.isDesktop)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: t.space.s2,
            runSpacing: t.space.s2,
            children: [
              AppButton(
                key: const ValueKey('sync_resend_otp_button'),
                label: resendLabel,
                variant: AppButtonVariant.secondary,
                loading: sending,
                onPressed: canResend ? onResend : null,
              ),
              AppButton.primary(
                key: const ValueKey('sync_verify_otp_button'),
                label: '登录',
                loading: verifying,
                onPressed: onVerify,
              ),
            ],
          )
        else ...[
          AppButton.primary(
            key: const ValueKey('sync_verify_otp_button'),
            label: '登录',
            loading: verifying,
            large: true,
            expand: true,
            onPressed: onVerify,
          ),
          SizedBox(height: t.space.s2),
          AppButton(
            key: const ValueKey('sync_resend_otp_button'),
            label: resendLabel,
            variant: AppButtonVariant.secondary,
            loading: sending,
            expand: true,
            onPressed: canResend ? onResend : null,
          ),
        ],
      ],
    );
  }
}

class _InlineFieldError extends StatelessWidget {
  const _InlineFieldError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              size: 14,
              color: t.colors.dangerFg,
            ),
          ),
          SizedBox(width: t.space.s1),
          Expanded(
            child: Text(
              message,
              style: t.text.footnote.copyWith(color: t.colors.dangerFg),
            ),
          ),
        ],
      ),
    );
  }
}
