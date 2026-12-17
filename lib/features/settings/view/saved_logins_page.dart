import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/read_status.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/local_only_badge.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/toast.dart';
import '../../accounts/accounts_controller.dart';

/// Settings › 已保存的登录（仅本机）(docs/design/04 §4, §7).
///
/// Lists accounts under web-reader-capable platforms and allows clearing the
/// device-local [SessionWebView] session per account or all at once via
/// `ReaderService.logout(accountId)`.
class SavedLoginsPage extends ConsumerStatefulWidget {
  const SavedLoginsPage({super.key});

  @override
  ConsumerState<SavedLoginsPage> createState() => _SavedLoginsPageState();
}

class _SavedLoginsPageState extends ConsumerState<SavedLoginsPage> {
  final Set<String> _clearingIds = {};
  bool _clearingAll = false;

  Future<void> _clearAccount(Platform platform, Account account) async {
    if (_clearingAll || _clearingIds.contains(account.id)) return;
    final ok = await showConfirmDialog(
      context,
      title: '清除 ${platform.name} · ${account.label} 的本机登录？',
      message: '这只会清除这台设备上保存的登录状态和网页 Cookie，不会删除订阅记录，也不影响其他设备。下次自动读取时需要重新登录。',
      confirmLabel: '清除登录',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _clearingIds.add(account.id));
    try {
      await ref.read(readerServiceProvider).logout(account.id);
      if (mounted) showToast(context, '已清除本机登录');
    } on Object {
      if (mounted) showToast(context, '清除失败，请重试');
    } finally {
      if (mounted) setState(() => _clearingIds.remove(account.id));
    }
  }

  Future<void> _clearAll(List<Account> accounts) async {
    if (_clearingAll || _clearingIds.isNotEmpty || accounts.isEmpty) return;
    final ok = await showConfirmDialog(
      context,
      title: '清除全部本机登录？',
      message: '将清除这台设备上所有账号保存的网页登录状态和 Cookie，不会删除你的订阅记录。',
      confirmLabel: '清除全部',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _clearingAll = true);
    var failed = 0;
    final reader = ref.read(readerServiceProvider);
    for (final account in accounts) {
      try {
        await reader.logout(account.id);
      } on Object {
        failed++;
      }
    }
    if (!mounted) return;
    setState(() => _clearingAll = false);
    if (failed == 0) {
      showToast(context, '已清除全部本机登录');
    } else if (failed == accounts.length) {
      showToast(context, '清除失败，请重试');
    } else {
      showToast(context, '已清除部分登录，另有 $failed 个账号清除失败');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final platformsAsync = ref.watch(platformsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('已保存的登录')),
      body: switch (platformsAsync) {
        AsyncValue(:final value?) => _buildForPlatforms(context, value),
        AsyncError() => EmptyState(
          icon: Icons.error_outline_rounded,
          iconColor: t.colors.dangerFg,
          title: '读取账号列表失败',
          action: AppButton.primary(
            label: '重试',
            onPressed: () => ref.invalidate(platformsProvider),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _buildForPlatforms(BuildContext context, List<Platform> platforms) {
    final t = context.tokens;
    final today = ref.watch(clockProvider).today();
    final readablePlatforms = [
      for (final p in platforms)
        if (p.supportsWebReader) p,
    ];

    final accountStates = <Platform, AsyncValue<List<Account>>>{
      for (final p in readablePlatforms)
        p: ref.watch(platformAccountsProvider(p.id)),
    };

    if (accountStates.values.any((s) => s.hasError && !s.hasValue)) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        iconColor: t.colors.dangerFg,
        title: '读取账号列表失败',
        action: AppButton.primary(
          label: '重试',
          onPressed: () {
            for (final p in readablePlatforms) {
              ref.invalidate(platformAccountsProvider(p.id));
            }
          },
        ),
      );
    }

    if (accountStates.values.any((s) => !s.hasValue)) {
      return const Center(child: CircularProgressIndicator());
    }

    final groups = <(Platform, List<Account>)>[
      for (final p in readablePlatforms)
        if ((accountStates[p]?.value ?? const []).isNotEmpty)
          (p, accountStates[p]!.value!),
    ];
    final allAccounts = [for (final (_, list) in groups) ...list];

    return ListView(
      padding: EdgeInsets.all(t.isDesktop ? t.space.s6 : t.space.s4),
      children: [
        ContentWidth(
          maxWidth: t.isDesktop ? 560 : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LocalOnlyBadge(filled: true, suffix: '不会上传云端，也不会同步到其他设备'),
              SizedBox(height: t.space.s4),
              if (groups.isEmpty)
                const EmptyState(
                  icon: Icons.lock_outline_rounded,
                  title: '还没有可清除的本机登录',
                  message: '支持自动读取的平台账号会显示在这里，可随时清除这台设备上保存的登录状态和 Cookie。',
                )
              else ...[
                for (final (platform, accounts) in groups)
                  GroupedSection(
                    title: platform.name,
                    children: [
                      for (final account in accounts)
                        _SavedLoginRow(
                          platform: platform,
                          account: account,
                          today: today,
                          busy:
                              _clearingAll || _clearingIds.contains(account.id),
                          onClear: () => _clearAccount(platform, account),
                        ),
                    ],
                  ),
                AppButton(
                  key: const ValueKey('clear_all_local_logins_button'),
                  label: '清除全部本机登录',
                  variant: AppButtonVariant.destructive,
                  loading: _clearingAll,
                  expand: !t.isDesktop,
                  onPressed: _clearingAll || _clearingIds.isNotEmpty
                      ? null
                      : () => _clearAll(allAccounts),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SavedLoginRow extends StatelessWidget {
  const _SavedLoginRow({
    required this.platform,
    required this.account,
    required this.today,
    required this.busy,
    required this.onClear,
  });

  final Platform platform;
  final Account account;
  final LocalDate today;
  final bool busy;
  final VoidCallback onClear;

  String _subtitle() {
    final readAt = account.lastReadAt == null
        ? null
        : formatTimestamp(account.lastReadAt!.toLocal(), today);
    return switch (account.readStatus) {
      ReadStatus.never => '未连接自动读取',
      ReadStatus.ok => readAt == null ? '已连接' : '上次读取 $readAt',
      ReadStatus.needsLogin =>
        readAt == null ? '需重新登录' : '需重新登录 · 上次读取 $readAt',
      ReadStatus.ruleError => readAt == null ? '读取失败' : '读取失败 · 上次读取 $readAt',
      ReadStatus.unsupported => '暂不支持自动读取',
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.formRowHeight),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: t.space.s4,
          vertical: t.space.s2,
        ),
        child: Row(
          children: [
            PlatformAvatar(platform: platform, size: 32),
            SizedBox(width: t.space.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(account.label, style: t.text.body),
                  SizedBox(height: t.space.s1 / 2),
                  Text(
                    _subtitle(),
                    style: t.text.footnote.copyWith(
                      color: t.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: t.space.s2),
            AppButton(
              key: ValueKey('clear_login_${account.id}'),
              label: '清除',
              variant: AppButtonVariant.text,
              loading: busy,
              onPressed: busy ? null : onClear,
            ),
          ],
        ),
      ),
    );
  }
}
