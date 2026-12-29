import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/account_label.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/read_channel.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/toast.dart';
import '../accounts_controller.dart';
import 'direct_secret_sheet.dart';

enum _AccountAction { rename, configureSecret, clearLogin, delete }

/// "⋯" on an account card (docs/design/02 §5 + V2): edit label, configure
/// direct secret, clear local login / direct credential, or delete account.
class AccountMenuButton extends ConsumerWidget {
  const AccountMenuButton({
    super.key,
    required this.platform,
    required this.account,
    required this.siblings,
  });

  final Platform platform;
  final Account account;
  final List<Account> siblings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final directChannel = directSecretChannelFor(platform);
    return PopupMenuButton<_AccountAction>(
      tooltip: '更多操作',
      icon: Icon(Icons.more_horiz_rounded, color: t.colors.textSecondary),
      onSelected: (a) => switch (a) {
        _AccountAction.rename => _rename(context, ref),
        _AccountAction.configureSecret => openDirectSecretDialog(
          context,
          platform: platform,
          account: account,
        ),
        _AccountAction.clearLogin => _clearLogin(context, ref),
        _AccountAction.delete => _delete(context, ref),
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: _AccountAction.rename,
          child: Text('编辑账号备注'),
        ),
        if (directChannel != null)
          PopupMenuItem(
            value: _AccountAction.configureSecret,
            child: Text(
              directChannel == ReadChannel.subUrl ? '配置订阅链接' : '配置 API Key',
            ),
          ),
        if (platform.supportsWebReader || directChannel != null)
          PopupMenuItem(
            value: _AccountAction.clearLogin,
            child: Text(directChannel != null ? '清除本机凭据' : '清除本机登录'),
          ),
        PopupMenuItem(
          value: _AccountAction.delete,
          child: Text('删除账号', style: TextStyle(color: t.colors.dangerFg)),
        ),
      ],
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final label = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(account: account, siblings: siblings),
    );
    if (label == null || !context.mounted) return;
    try {
      await ref
          .read(accountRepositoryProvider)
          .update(account.copyWith(label: label));
      if (context.mounted) showToast(context, '已保存');
    } on Object catch (_) {
      if (context.mounted) showToast(context, '保存失败，请重试');
    }
  }

  Future<void> _clearLogin(BuildContext context, WidgetRef ref) async {
    final directChannel = directSecretChannelFor(platform);
    final isDirect = directChannel != null;
    final ok = await showConfirmDialog(
      context,
      title: isDirect
          ? '清除 ${platform.name} · ${account.label} 的本机凭据？'
          : '清除 ${platform.name} · ${account.label} 的本机登录？',
      message: isDirect
          ? '这只会清除本机钥匙串中保存的${readChannelLabel(directChannel)}，不会删除订阅记录。'
          : '这只会清除这台设备上保存的登录状态和网页 Cookie，不会删除订阅记录。下次自动读取时需要重新登录。',
      confirmLabel: isDirect ? '清除凭据' : '清除登录',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    // Read both up front: logout must run even if the card is gone meanwhile.
    final vault = ref.read(directSecretVaultProvider);
    final reader = ref.read(readerServiceProvider);
    try {
      if (directChannel != null) {
        await vault.deleteSecret(
          accountId: account.id,
          channel: directChannel.wireValue,
        );
      }
      await reader.logout(account.id);
      if (context.mounted) {
        showToast(context, isDirect ? '已清除本机凭据' : '已清除本机登录');
      }
    } on Object catch (_) {
      if (context.mounted) showToast(context, '清除失败，请重试');
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      title: '删除 ${platform.name} · ${account.label}？',
      message: '这个账号下的订阅会一起删除，本机保存的登录也会一起清除。',
      confirmLabel: '删除账号',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(accountRepositoryProvider).delete(account.id);
      if (context.mounted) showToast(context, '已删除账号');
    } on Object catch (_) {
      if (context.mounted) showToast(context, '删除失败，请重试');
    }
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.account, required this.siblings});

  final Account account;
  final List<Account> siblings;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(
    text: AccountLabel.shown(widget.account.label) ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final error = validateAccountLabel(
      _controller.text,
      widget.siblings,
      exceptId: widget.account.id,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final label = _controller.text.trim();
    Navigator.of(context).pop(
      label.isEmpty
          ? AccountLabel.next([
              for (final a in widget.siblings)
                if (a.id != widget.account.id) a.label,
            ])
          : label,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('编辑账号备注'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 60,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: '选填，如邮箱或「工作号」',
          errorText: _error,
          counterText: '',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }
}
