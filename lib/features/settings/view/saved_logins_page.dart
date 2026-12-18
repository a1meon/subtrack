import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/credential_vault.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/read_channel.dart';
import '../../../domain/entities/read_status.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../shared/format.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/toast.dart';
import '../../accounts/accounts_controller.dart';

/// Settings › 已保存的登录（仅本机）(V2 3-section local credential manager):
/// 1. WebView login sessions (`ReaderService.logout`)
/// 2. Device Keychain autofill passwords (`CredentialVault`)
/// 3. Direct-read secrets — VPN subscription URLs & API Keys (`DirectSecretVault`)
///
/// Strictly masked: NEVER displays raw passwords, full VPN URLs, or API keys.
class SavedLoginsPage extends ConsumerStatefulWidget {
  const SavedLoginsPage({super.key});

  @override
  ConsumerState<SavedLoginsPage> createState() => _SavedLoginsPageState();
}

class _DirectSecretEntry {
  const _DirectSecretEntry({
    required this.platform,
    required this.account,
    required this.channel,
    required this.maskedSummary,
  });

  final Platform platform;
  final Account account;
  final ReadChannel channel;
  final String maskedSummary;
}

class _SavedLoginsPageState extends ConsumerState<SavedLoginsPage> {
  final Set<String> _clearingIds = {};
  bool _clearingAll = false;
  final Set<String> _deletingCredIds = {};
  bool _clearingAllCreds = false;
  final Set<String> _deletingDirectIds = {};
  bool _clearingAllDirect = false;

  int _directSecretEpoch = 0;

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

  Future<void> _deleteCredential(SavedCredentialMeta meta) async {
    if (_clearingAllCreds || _deletingCredIds.contains(meta.id)) return;
    final ok = await showConfirmDialog(
      context,
      title: '删除 ${meta.username} 的自动填充密码？',
      message: '将从本机钥匙串移除 ${meta.origin} 的已存凭据，下次登录需重新输入。',
      confirmLabel: '删除密码',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _deletingCredIds.add(meta.id));
    try {
      await ref.read(credentialVaultProvider).delete(meta.id);
      if (mounted) showToast(context, '已删除自动填充密码');
    } on Object {
      if (mounted) showToast(context, '删除失败，请重试');
    } finally {
      if (mounted) setState(() => _deletingCredIds.remove(meta.id));
    }
  }

  Future<void> _clearAllCredentials() async {
    if (_clearingAllCreds || _deletingCredIds.isNotEmpty) return;
    final ok = await showConfirmDialog(
      context,
      title: '清除全部自动填充密码？',
      message: '将清空本机钥匙串中保存的所有网页自动填充账号密码，不可撤销。',
      confirmLabel: '清除全部密码',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _clearingAllCreds = true);
    try {
      await ref.read(credentialVaultProvider).deleteAll();
      if (mounted) showToast(context, '已清除全部自动填充密码');
    } on Object {
      if (mounted) showToast(context, '清除失败，请重试');
    } finally {
      if (mounted) setState(() => _clearingAllCreds = false);
    }
  }

  Future<void> _deleteDirectSecret(_DirectSecretEntry entry) async {
    if (_clearingAllDirect || _deletingDirectIds.contains(entry.account.id)) {
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: '清除 ${entry.platform.name} · ${entry.account.label} 的直连凭据？',
      message: '将从本机钥匙串移除已保存的${readChannelLabel(entry.channel)}，不会删除订阅记录。',
      confirmLabel: '清除凭据',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _deletingDirectIds.add(entry.account.id));
    // Read both up front: logout must run even if the page is left meanwhile.
    final vault = ref.read(directSecretVaultProvider);
    final reader = ref.read(readerServiceProvider);
    try {
      await vault.deleteSecret(
        accountId: entry.account.id,
        channel: entry.channel.wireValue,
      );
      await reader.logout(entry.account.id);
      if (!mounted) return;
      setState(() => _directSecretEpoch++);
      showToast(context, '已清除直连凭据');
    } on Object {
      if (mounted) showToast(context, '清除失败，请重试');
    } finally {
      if (mounted) setState(() => _deletingDirectIds.remove(entry.account.id));
    }
  }

  Future<void> _clearAllDirectSecrets(List<_DirectSecretEntry> entries) async {
    if (_clearingAllDirect ||
        _deletingDirectIds.isNotEmpty ||
        entries.isEmpty) {
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: '清除全部直连凭据？',
      message: '将清空本机钥匙串中保存的所有 VPN 订阅链接与 API Key，不会删除订阅记录。',
      confirmLabel: '清除全部凭据',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _clearingAllDirect = true);
    var failed = 0;
    final vault = ref.read(directSecretVaultProvider);
    final reader = ref.read(readerServiceProvider);
    for (final entry in entries) {
      try {
        await vault.deleteSecret(
          accountId: entry.account.id,
          channel: entry.channel.wireValue,
        );
        await reader.logout(entry.account.id);
      } on Object {
        failed++;
      }
    }
    if (!mounted) return;
    setState(() {
      _clearingAllDirect = false;
      _directSecretEpoch++;
    });
    if (failed == 0) {
      showToast(context, '已清除全部直连凭据');
    } else {
      showToast(context, '清除直连凭据时有 $failed 项失败');
    }
  }

  Future<List<_DirectSecretEntry>> _loadDirectSecrets(
    List<(Platform, List<Account>)> directPlatformAccounts,
  ) async {
    final vault = ref.read(directSecretVaultProvider);
    final entries = <_DirectSecretEntry>[];
    for (final (platform, accounts) in directPlatformAccounts) {
      final channel = directSecretChannelFor(platform);
      if (channel == null) continue;
      for (final account in accounts) {
        final raw = await vault.readSecret(
          accountId: account.id,
          channel: channel.wireValue,
        );
        if (raw != null && raw.trim().isNotEmpty) {
          entries.add(
            _DirectSecretEntry(
              platform: platform,
              account: account,
              channel: channel,
              maskedSummary: maskSecretSummary(raw, channel: channel),
            ),
          );
        }
      }
    }
    return entries;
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
    final directPlatforms = [
      for (final p in platforms)
        if (supportsDirectSecret(p)) p,
    ];
    final watchedPlatforms = {
      for (final p in readablePlatforms) p.id: p,
      for (final p in directPlatforms) p.id: p,
    }.values.toList();

    final accountStates = <String, AsyncValue<List<Account>>>{
      for (final p in watchedPlatforms)
        p.id: ref.watch(platformAccountsProvider(p.id)),
    };

    if (accountStates.values.any((s) => s.hasError && !s.hasValue)) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        iconColor: t.colors.dangerFg,
        title: '读取账号列表失败',
        action: AppButton.primary(
          label: '重试',
          onPressed: () {
            for (final p in watchedPlatforms) {
              ref.invalidate(platformAccountsProvider(p.id));
            }
          },
        ),
      );
    }

    if (accountStates.values.any((s) => !s.hasValue)) {
      return const Center(child: CircularProgressIndicator());
    }

    bool hasLocalWebSession(Account a) =>
        a.readStatus == ReadStatus.ok ||
        a.readStatus == ReadStatus.needsLogin ||
        a.readStatus == ReadStatus.ruleError;

    final webEntries = <(Platform, Account)>[
      for (final p in readablePlatforms)
        for (final a in accountStates[p.id]?.value ?? const <Account>[])
          if (hasLocalWebSession(a)) (p, a),
    ];
    final allWebAccounts = [for (final (_, a) in webEntries) a];

    final directPlatformAccounts = <(Platform, List<Account>)>[
      for (final p in directPlatforms)
        if ((accountStates[p.id]?.value ?? const []).isNotEmpty)
          (p, accountStates[p.id]!.value!),
    ];

    final vault = ref.watch(credentialVaultProvider);

    return StreamBuilder<List<SavedCredentialMeta>>(
      stream: vault.watchAll(),
      builder: (context, credSnap) {
        final credentials = credSnap.data ?? const <SavedCredentialMeta>[];
        return FutureBuilder<List<_DirectSecretEntry>>(
          key: ValueKey(
            'direct_secrets_${_directSecretEpoch}_${directPlatformAccounts.length}',
          ),
          future: _loadDirectSecrets(directPlatformAccounts),
          builder: (context, directSnap) {
            final directEntries =
                directSnap.data ?? const <_DirectSecretEntry>[];
            final allEmpty =
                webEntries.isEmpty &&
                credentials.isEmpty &&
                directEntries.isEmpty;

            return ListView(
              padding: t.isDesktop
                  ? EdgeInsets.symmetric(
                      horizontal: t.space.s8,
                      vertical: t.space.s6,
                    )
                  : EdgeInsets.symmetric(
                      horizontal: t.space.s5,
                      vertical: t.space.s5,
                    ),
              children: [
                ContentWidth(
                  maxWidth: t.isDesktop ? 540 : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (allEmpty)
                        const EmptyState(
                          icon: Icons.lock_outline_rounded,
                          title: '暂无保存记录',
                        )
                      else ...[
                        // Section 1: WebView login sessions.
                        if (webEntries.isNotEmpty) ...[
                          GroupedSection(
                            title: '网页登录会话',
                            dividerInset: 44,
                            bottomSpacing: webEntries.length < 2,
                            children: [
                              for (final (platform, account) in webEntries)
                                _SavedLoginRow(
                                  platform: platform,
                                  account: account,
                                  today: today,
                                  busy:
                                      _clearingAll ||
                                      _clearingIds.contains(account.id),
                                  onClear: () =>
                                      _clearAccount(platform, account),
                                ),
                            ],
                          ),
                          if (webEntries.length >= 2)
                            _ClearAllTextAction(
                              buttonKey: const ValueKey(
                                'clear_all_local_logins_button',
                              ),
                              label: '清除全部网页会话',
                              loading: _clearingAll,
                              onPressed: _clearingAll || _clearingIds.isNotEmpty
                                  ? null
                                  : () => _clearAll(allWebAccounts),
                            ),
                        ],

                        // Section 2: Keychain autofill credentials.
                        if (credentials.isNotEmpty) ...[
                          GroupedSection(
                            title: '钥匙串自动填充',
                            dividerInset: 44,
                            bottomSpacing: credentials.length < 2,
                            children: [
                              for (final meta in credentials)
                                _SavedCredentialRow(
                                  meta: meta,
                                  today: today,
                                  busy:
                                      _clearingAllCreds ||
                                      _deletingCredIds.contains(meta.id),
                                  onDelete: () => _deleteCredential(meta),
                                ),
                            ],
                          ),
                          if (credentials.length >= 2)
                            _ClearAllTextAction(
                              buttonKey: const ValueKey(
                                'clear_all_credentials_button',
                              ),
                              label: '清除全部自动填充密码',
                              loading: _clearingAllCreds,
                              onPressed:
                                  _clearingAllCreds ||
                                      _deletingCredIds.isNotEmpty
                                  ? null
                                  : _clearAllCredentials,
                            ),
                        ],

                        // Section 3: Direct-read secrets (VPN sub_url & API Key).
                        if (directEntries.isNotEmpty) ...[
                          GroupedSection(
                            title: '直连凭据',
                            dividerInset: 44,
                            bottomSpacing: directEntries.length < 2,
                            children: [
                              for (final entry in directEntries)
                                _DirectSecretRow(
                                  entry: entry,
                                  busy:
                                      _clearingAllDirect ||
                                      _deletingDirectIds.contains(
                                        entry.account.id,
                                      ),
                                  onDelete: () => _deleteDirectSecret(entry),
                                ),
                            ],
                          ),
                          if (directEntries.length >= 2)
                            _ClearAllTextAction(
                              buttonKey: const ValueKey(
                                'clear_all_direct_secrets_button',
                              ),
                              label: '清除全部直连凭据',
                              loading: _clearingAllDirect,
                              onPressed:
                                  _clearingAllDirect ||
                                      _deletingDirectIds.isNotEmpty
                                  ? null
                                  : () => _clearAllDirectSecrets(directEntries),
                            ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ClearAllTextAction extends StatelessWidget {
  const _ClearAllTextAction({
    required this.buttonKey,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final Key buttonKey;
  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Padding(
      padding: EdgeInsets.only(top: t.space.s2, bottom: t.space.s6),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          key: buttonKey,
          onPressed: loading ? null : onPressed,
          style: TextButton.styleFrom(
            foregroundColor: c.dangerFg,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            minimumSize: const Size(0, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: loading
              ? SizedBox.square(
                  dimension: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.dangerFg,
                  ),
                )
              : Text(
                  label,
                  style: t.text.subhead.copyWith(
                    color: c.dangerFg,
                    fontWeight: FontWeight.w500,
                  ),
                ),
        ),
      ),
    );
  }
}

class _QuietRemoveAction extends StatelessWidget {
  const _QuietRemoveAction({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return TextButton(
      onPressed: busy ? null : onPressed,
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.pressed)) {
            return c.dangerFg;
          }
          return c.textSecondary;
        }),
        overlayColor: WidgetStatePropertyAll(c.dangerBg),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(0, 30)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: busy
          ? SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: c.textSecondary,
              ),
            )
          : Text(
              label,
              style: t.text.subhead.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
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
        : formatTimestamp(account.lastReadAt!, today);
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
      constraints: BoxConstraints(minHeight: t.isDesktop ? 44 : 52),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s2),
        child: Row(
          children: [
            PlatformAvatar(platform: platform, size: 32),
            SizedBox(width: t.space.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${platform.name} · ${account.label}',
                    style: t.text.headline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _subtitle(),
                    style: t.text.footnote.copyWith(
                      fontSize: 12.5,
                      color: t.colors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: t.space.s2),
            _QuietRemoveAction(
              key: ValueKey('clear_login_${account.id}'),
              label: '清除',
              busy: busy,
              onPressed: onClear,
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedCredentialRow extends StatelessWidget {
  const _SavedCredentialRow({
    required this.meta,
    required this.today,
    required this.busy,
    required this.onDelete,
  });

  final SavedCredentialMeta meta;
  final LocalDate today;
  final bool busy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.isDesktop ? 44 : 52),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s2),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: c.bgSubtle,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.key_outlined, size: 16, color: c.textSecondary),
            ),
            SizedBox(width: t.space.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meta.username,
                    style: t.text.headline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${meta.origin} · •••••• · ${formatTimestamp(meta.updatedAt, today)}',
                    style: t.text.footnote.copyWith(
                      fontSize: 12.5,
                      color: c.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: t.space.s2),
            _QuietRemoveAction(
              key: ValueKey('delete_credential_${meta.id}'),
              label: '删除',
              busy: busy,
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectSecretRow extends StatelessWidget {
  const _DirectSecretRow({
    required this.entry,
    required this.busy,
    required this.onDelete,
  });

  final _DirectSecretEntry entry;
  final bool busy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.isDesktop ? 44 : 52),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s2),
        child: Row(
          children: [
            PlatformAvatar(platform: entry.platform, size: 32),
            SizedBox(width: t.space.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.platform.name} · ${entry.account.label}',
                    style: t.text.headline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${readChannelLabel(entry.channel)} · ${entry.maskedSummary}',
                    style: t.text.footnote.copyWith(
                      fontSize: 12.5,
                      color: c.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: t.space.s2),
            _QuietRemoveAction(
              key: ValueKey('delete_direct_secret_${entry.account.id}'),
              label: '清除',
              busy: busy,
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
