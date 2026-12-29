import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_banner.dart';
import '../../../shared/widgets/app_button.dart';

/// Email + 6-digit OTP / confirmation-link login form.
///
/// Minimal presentation widget with zero explanatory filler paragraphs.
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
    this.onPasteLink,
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
    this.waitingNumber,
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
  final VoidCallback? onPasteLink;
  final VoidCallback onChangeEmail;
  final ValueChanged<String>? onEmailChanged;
  final ValueChanged<String>? onCodeChanged;
  final bool enabled;

  /// Set while any device may open the link; the browser shows this number.
  final String? waitingNumber;

  bool get _busy => sendingCode || verifyingCode;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final canSend = enabled && !_busy;
    final canResend = enabled && !_busy && resendSecondsRemaining <= 0;

    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (bannerMessage != null) ...[
            AppBanner(
              tone: bannerTone,
              message: bannerMessage!,
              actionLabel: retryLabel,
              onAction: _busy ? null : onRetry,
            ),
            SizedBox(height: t.space.s4),
          ],
          if (!codeSent) ...[
            _EmailStep(
              controller: emailController,
              focusNode: emailFocusNode,
              error: emailError,
              enabled: canSend,
              sending: sendingCode,
              verifying: verifyingCode,
              onChanged: onEmailChanged,
              onSubmit: canSend ? onSendCode : null,
              onPasteLink: canSend ? onPasteLink : null,
            ),
          ] else ...[
            _OtpStep(
              email: emailController.text.trim(),
              waitingNumber: waitingNumber,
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
              onPasteLink: enabled && !_busy ? onPasteLink : null,
              onResend: canResend ? onSendCode : null,
              onChangeEmail: enabled && !_busy ? onChangeEmail : null,
            ),
          ],
        ],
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
    required this.verifying,
    required this.onChanged,
    required this.onSubmit,
    required this.onPasteLink,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? error;
  final bool enabled;
  final bool sending;
  final bool verifying;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmit;
  final VoidCallback? onPasteLink;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
              hintText: '邮箱地址',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 18),
            ),
          ),
        ),
        if (error != null) ...[
          SizedBox(height: t.space.s2),
          _InlineFieldError(error!),
        ],
        SizedBox(height: t.space.s4),
        if (t.isDesktop)
          Row(
            children: [
              if (onPasteLink != null)
                AppButton(
                  key: const ValueKey('sync_paste_link_button'),
                  label: '粘贴邮件链接',
                  variant: AppButtonVariant.text,
                  loading: verifying,
                  onPressed: onPasteLink,
                ),
              const Spacer(),
              AppButton.primary(
                key: const ValueKey('sync_send_otp_button'),
                label: '发送登录邮件',
                loading: sending,
                onPressed: onSubmit,
              ),
            ],
          )
        else ...[
          AppButton.primary(
            key: const ValueKey('sync_send_otp_button'),
            label: '发送登录邮件',
            loading: sending,
            large: true,
            expand: true,
            onPressed: onSubmit,
          ),
          if (onPasteLink != null) ...[
            SizedBox(height: t.space.s2),
            Center(
              child: AppButton(
                key: const ValueKey('sync_paste_link_button'),
                label: '粘贴邮件链接',
                variant: AppButtonVariant.text,
                loading: verifying,
                onPressed: onPasteLink,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _OtpStep extends StatelessWidget {
  const _OtpStep({
    required this.email,
    required this.waitingNumber,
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
    required this.onPasteLink,
    required this.onResend,
    required this.onChangeEmail,
  });

  final String email;
  final String? waitingNumber;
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
  final VoidCallback? onPasteLink;
  final VoidCallback? onResend;
  final VoidCallback? onChangeEmail;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final resendLabel = resendSecondsRemaining > 0
        ? '$resendSecondsRemaining 秒后重发'
        : '重新发送';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.mail_outline_rounded, size: 16, color: c.textSecondary),
            SizedBox(width: t.space.s2),
            Expanded(
              child: Text(
                email,
                style: t.text.subhead.copyWith(fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            AppButton(
              key: const ValueKey('sync_change_email_button'),
              label: '更换',
              variant: AppButtonVariant.text,
              onPressed: onChangeEmail,
            ),
          ],
        ),
        SizedBox(height: t.space.s2),
        if (waitingNumber case final number?) ...[
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.6,
                    color: c.textSecondary,
                  ),
                ),
                SizedBox(width: t.space.s2),
                Text(
                  '等待确认 · 编号 $number',
                  style: t.text.subhead.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          SizedBox(height: t.space.s2),
        ],
        Text(
          waitingNumber == null
              ? '在这台设备上打开最新一封邮件，点 Sign in 会自动回到这里完成登录。'
                    '也可以复制邮件里的链接粘贴到下面。'
              : '在手机或电脑上打开最新一封邮件，点 Sign in，这里会自动登录。'
                    '点开的网页会显示相同的编号。只点你自己刚发起的邮件。',
          style: t.text.footnote.copyWith(color: c.textSecondary, height: 1.5),
        ),
        SizedBox(height: t.space.s3),
        Semantics(
          textField: true,
          label: '验证码或确认链接',
          child: TextField(
            key: const ValueKey('sync_otp_field'),
            controller: codeController,
            focusNode: codeFocusNode,
            enabled: enabled,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            autocorrect: false,
            enableSuggestions: false,
            style: t.text.body,
            onChanged: onCodeChanged,
            onSubmitted: (_) => onVerify?.call(),
            decoration: InputDecoration(
              hintText: '验证码或邮件链接',
              prefixIcon: const Icon(Icons.pin_outlined, size: 18),
              suffixIcon: onPasteLink == null
                  ? null
                  : TextButton(
                      key: const ValueKey('sync_paste_link_button'),
                      onPressed: onPasteLink,
                      style: TextButton.styleFrom(
                        foregroundColor: c.textSecondary,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        '粘贴链接',
                        style: t.text.footnote.copyWith(
                          color: c.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
            ),
          ),
        ),
        if (codeError != null) ...[
          SizedBox(height: t.space.s2),
          _InlineFieldError(codeError!),
        ],
        SizedBox(height: t.space.s4),
        if (t.isDesktop)
          Row(
            children: [
              AppButton(
                key: const ValueKey('sync_resend_otp_button'),
                label: resendLabel,
                variant: AppButtonVariant.secondary,
                loading: sending,
                onPressed: canResend ? onResend : null,
              ),
              const Spacer(),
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
