import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/direct_secret_vault.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/read_channel.dart';
import '../../../domain/entities/read_result.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/local_only_badge.dart';
import '../../../shared/widgets/toast.dart';
import '../accounts_controller.dart';

/// Opens the V2 frosted-glass dialog to configure a device-local direct-read
/// secret (VPN `sub_url` or DeepSeek `api_key`) and immediately refresh quota.
///
/// When [account] is `null`, a new account is created on [platform] using the
/// entered label before writing the secret into [directSecretVaultProvider].
/// Returns `true` if the secret was saved.
Future<bool> openDirectSecretDialog(
  BuildContext context, {
  required Platform platform,
  Account? account,
}) async {
  final channel = directSecretChannelFor(platform);
  if (channel == null) return false;
  final reduced = AppMotionV2.isReduced(context);
  final saved = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭凭据配置',
    barrierColor: Colors.transparent,
    transitionDuration: reduced ? AppMotionV2.reduced : AppMotionV2.smooth,
    pageBuilder: (dialogContext, _, _) => _DirectSecretDialog(
      platform: platform,
      channel: channel,
      account: account,
    ),
    transitionBuilder: (ctx, animation, _, child) {
      final c = ctx.tokens.colors;
      final t = AppMotionV2.decel.transform(animation.value).clamp(0.0, 1.0);
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(ctx).maybePop(false),
              child: Opacity(
                opacity: t,
                child: ColoredBox(color: c.scrim),
              ),
            ),
          ),
          FadeTransition(opacity: animation, child: child),
        ],
      );
    },
  );
  return saved ?? false;
}

class _DirectSecretDialog extends ConsumerStatefulWidget {
  const _DirectSecretDialog({
    required this.platform,
    required this.channel,
    this.account,
  });

  final Platform platform;
  final ReadChannel channel;
  final Account? account;

  @override
  ConsumerState<_DirectSecretDialog> createState() =>
      _DirectSecretDialogState();
}

class _DirectSecretDialogState extends ConsumerState<_DirectSecretDialog> {
  final _labelCtrl = TextEditingController();
  final _secretCtrl = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  String? _maskedExisting;
  String? _error;

  /// The account to write to. Kept after a failed save so a retry reuses the
  /// account it already created.
  late String? _accountId = widget.account?.id;

  @override
  void initState() {
    super.initState();
    _labelCtrl.text = widget.account?.label ?? '默认账号';
    if (widget.account != null) {
      _loadExistingSummary(widget.account!.id);
    }
  }

  Future<void> _loadExistingSummary(String accountId) async {
    final existing = await ref
        .read(directSecretVaultProvider)
        .readSecret(accountId: accountId, channel: widget.channel.wireValue);
    if (!mounted) return;
    if (existing != null && existing.trim().isNotEmpty) {
      setState(() {
        _maskedExisting = maskSecretSummary(existing, channel: widget.channel);
      });
    }
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _secretCtrl.dispose();
    super.dispose();
  }

  String _validateSecret(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return widget.channel == ReadChannel.subUrl
          ? '请粘贴 HTTPS 订阅链接'
          : '请粘贴 API Key';
    }
    if (widget.channel == ReadChannel.subUrl) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null ||
          uri.scheme.toLowerCase() != 'https' ||
          uri.host.trim().isEmpty) {
        return '仅支持 https:// 开头的订阅链接';
      }
    }
    return '';
  }

  Future<void> _submit({required bool refreshNow}) async {
    if (_saving) return;
    final secret = _secretCtrl.text.trim();
    final secretErr = _validateSecret(secret);
    if (secretErr.isNotEmpty) {
      setState(() => _error = secretErr);
      return;
    }

    var accountId = _accountId;
    if (accountId == null) {
      final label = _labelCtrl.text.trim();
      final siblings =
          ref.read(platformAccountsProvider(widget.platform.id)).value ??
          const <Account>[];
      final labelErr = validateAccountLabel(label, siblings);
      if (labelErr != null) {
        setState(() => _error = labelErr);
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    // Closing the dialog mid-save must not leave an account without its secret.
    final vault = ref.read(directSecretVaultProvider);
    try {
      if (accountId == null) {
        final created = await ref
            .read(accountRepositoryProvider)
            .create(
              platformId: widget.platform.id,
              label: _labelCtrl.text.trim(),
            );
        accountId = created.id;
        _accountId = accountId;
      }

      await vault.writeSecret(
        accountId: accountId,
        channel: widget.channel.wireValue,
        secret: secret,
      );
      if (!mounted) return;

      if (refreshNow) {
        final message = await _readAfterSave(accountId);
        if (!mounted) return;
        showToast(context, message);
      } else {
        showToast(context, '已保存到本机钥匙串');
      }

      if (mounted) Navigator.of(context).pop(true);
    } on DirectSecretVaultUnavailableException catch (e) {
      _fail(e.message);
    } on ArgumentError catch (e) {
      _fail(e.name == 'label' ? '这个平台已有同名账号，请换一个备注' : '保存失败，请检查输入后重试');
    } on Object catch (_) {
      _fail('保存失败，请检查输入后重试');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = message;
    });
  }

  /// Reads once with the secret just saved; a failure here must not look like
  /// a failed save. Returns the toast text.
  Future<String> _readAfterSave(String accountId) async {
    final reader = ref.read(readerServiceProvider);
    try {
      switch (await reader.refresh(accountId)) {
        case ReadOk(:final snapshot):
          await reader.applySnapshot(accountId, snapshot);
          return '已保存凭据并刷新 ${widget.platform.name}';
        case ReadNeedsLogin():
          return '凭据已保存，但认证未通过，请检查链接或 Key';
        case ReadRuleError():
          return '凭据已保存，本次读取失败，可稍后重试';
        case ReadNoSubscription():
          return '凭据已保存，当前未读取到有效套餐';
        case ReadUnsupported():
          return '凭据已保存';
      }
    } on Object {
      return '凭据已保存，本次读取失败，可稍后重试';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final isSubUrl = widget.channel == ReadChannel.subUrl;
    final title = isSubUrl
        ? '配置 ${widget.platform.name} 订阅链接'
        : '配置 ${widget.platform.name} API Key';
    final fieldLabel = isSubUrl ? '订阅链接（HTTPS）' : 'API Key';
    final hint = isSubUrl ? 'https://example.com/sub/...' : 'sk-...';
    final radius = BorderRadius.circular(t.radius.lg);

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      insetPadding: EdgeInsets.all(t.space.s5),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: RepaintBoundary(
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.bgElevated,
                  borderRadius: radius,
                  border: Border.all(color: c.borderDefault),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(t.space.s5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(title, style: t.text.title2)),
                            IconButton(
                              tooltip: '关闭',
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.of(context).pop(false),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: t.space.s2),
                        const LocalOnlyBadge(
                          filled: true,
                          suffix: '仅存本机钥匙串，绝不上云',
                        ),
                        SizedBox(height: t.space.s4),
                        if (widget.account == null) ...[
                          Text(
                            '账号备注',
                            style: t.text.footnote.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                          SizedBox(height: t.space.s1),
                          TextField(
                            key: const ValueKey('direct_secret_label_input'),
                            controller: _labelCtrl,
                            decoration: const InputDecoration(
                              hintText: '如 主力节点 / 个人 Key',
                            ),
                          ),
                          SizedBox(height: t.space.s3),
                        ],
                        Text(
                          fieldLabel,
                          style: t.text.footnote.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                        SizedBox(height: t.space.s1),
                        TextField(
                          key: const ValueKey('direct_secret_value_input'),
                          controller: _secretCtrl,
                          obscureText: _obscure,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: InputDecoration(
                            hintText: _maskedExisting != null
                                ? '重新输入以替换（当前：$_maskedExisting）'
                                : hint,
                            suffixIcon: IconButton(
                              key: const ValueKey('direct_secret_toggle_vis'),
                              tooltip: _obscure ? '显示输入内容' : '隐藏输入内容',
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 18,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        if (_maskedExisting != null) ...[
                          SizedBox(height: t.space.s2),
                          Text(
                            '已配置：$_maskedExisting',
                            style: t.text.caption.copyWith(
                              color: c.textTertiary,
                            ),
                          ),
                        ],
                        if (_error != null) ...[
                          SizedBox(height: t.space.s2),
                          Text(
                            _error!,
                            style: t.text.footnote.copyWith(color: c.dangerFg),
                          ),
                        ],
                        SizedBox(height: t.space.s5),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AppButton(
                              label: '取消',
                              variant: AppButtonVariant.text,
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.of(context).pop(false),
                            ),
                            SizedBox(width: t.space.s2),
                            AppButton.primary(
                              key: const ValueKey('direct_secret_save_button'),
                              label: '保存并立即读取',
                              loading: _saving,
                              onPressed: _saving
                                  ? null
                                  : () => _submit(refreshNow: true),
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
    );
  }
}
