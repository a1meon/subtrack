import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/env.dart';
import '../../../app/routes.dart';
import '../../../app/sync_recovery.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/toast.dart';
import '../../../standalone/mac_email_auth.dart';
import '../../home/home_controller.dart';
import '../sync_format.dart';
import '../sync_preview.dart';
import 'otp_login_section.dart';
import 'signed_in_sync_section.dart';
import 'sync_status_card.dart';

/// Sign-out confirmation copy.
const syncSignOutConfirmMessage = '退出后本机订阅记录会保留，云端数据不会删除。';

/// Cloud sync & email OTP / link login page.
class SyncAccountPage extends ConsumerStatefulWidget {
  const SyncAccountPage({super.key});

  @override
  ConsumerState<SyncAccountPage> createState() => _SyncAccountPageState();
}

class _SyncAccountPageState extends ConsumerState<SyncAccountPage> {
  bool _signingOut = false;
  bool _connecting = false;

  Future<void> _retryStartup() async {
    if (_connecting) return;
    setState(() => _connecting = true);
    try {
      final ready = await ref.read(retrySyncStartupProvider)();
      if (mounted && !ready) showToast(context, '暂时无法连接，本机记录已保留');
    } on Object {
      if (mounted) showToast(context, '暂时无法连接，本机记录已保留');
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _syncNow() async {
    try {
      await ref.read(syncServiceProvider).syncNow();
    } on Object {
      if (mounted) showToast(context, '同步未完成，请稍后重试');
    }
  }

  Future<void> _confirmSignOut() async {
    if (_signingOut) return;
    final confirmed = await showConfirmDialog(
      context,
      title: '退出云同步？',
      message: ref.read(syncPreviewProvider) == null
          ? syncSignOutConfirmMessage
          : '本机记录和模拟副本都会保留。',
      confirmLabel: '退出登录',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _signingOut = true);
    try {
      await ref.read(syncServiceProvider).signOut();
      if (!mounted) return;
      setState(() => _signingOut = false);
      showToast(context, '已退出云同步');
    } on Object {
      if (!mounted) return;
      setState(() => _signingOut = false);
      showToast(context, '操作未能完成，请稍后重试。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final asyncState = ref.watch(syncStateProvider);
    final preview = ref.watch(syncPreviewProvider);
    final pending = ref.watch(pendingChangesProvider);
    final now = ref.watch(clockProvider).now();

    return Scaffold(
      appBar: AppBar(title: Text(preview == null ? '云同步' : '云同步 · 模拟')),
      body: switch (asyncState) {
        AsyncValue(:final value?) => ListView(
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
                  if (preview != null) ...[
                    Text(
                      '仅在本机保存，不上传数据',
                      style: t.text.subhead.copyWith(
                        color: t.colors.textSecondary,
                      ),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: preview.offline,
                      builder: (context, offline, _) => SwitchListTile.adaptive(
                        key: const ValueKey('simulate_offline'),
                        contentPadding: EdgeInsets.zero,
                        title: Text('模拟断网', style: t.text.body),
                        value: offline,
                        onChanged:
                            value is SyncSyncing || _connecting || _signingOut
                            ? null
                            : (v) async {
                                preview.offline.value = v;
                                if (value.email != null) await _syncNow();
                              },
                      ),
                    ),
                    SizedBox(height: t.space.s3),
                  ],
                  if (pending.hasError)
                    Text(
                      '读取待同步更改失败',
                      style: t.text.footnote.copyWith(color: t.colors.dangerFg),
                    ),
                  _buildContent(value, now, preview, pending.value ?? 0),
                ],
              ),
            ),
          ],
        ),
        AsyncError() => EmptyState(
          icon: Icons.error_outline_rounded,
          iconColor: t.colors.dangerFg,
          title: '读取同步状态失败',
          action: AppButton.primary(
            label: '重试',
            onPressed: () => ref.invalidate(syncStateProvider),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _buildContent(
    SyncState state,
    DateTime now,
    SyncPreview? preview,
    int pending,
  ) {
    if (state is SyncNotConfigured) {
      if (!AppEnv.localTrial && AppEnv.hasSupabase) {
        return SyncStatusCard(
          title: '云同步启动失败',
          subtitle: '本机记录已保留',
          tone: SyncCardTone.warning,
          icon: Icons.cloud_off_rounded,
          actionLabel: '重新连接',
          actionLoading: _connecting,
          onAction: _connecting ? null : _retryStartup,
        );
      }
      if (macLoginEnabled) {
        return SyncStatusCard(
          title: '仅本地模式',
          subtitle: '邮箱登录仅用于验证身份，订阅不会上传。',
          tone: SyncCardTone.neutral,
          icon: Icons.computer_rounded,
          actionLabel: ref.watch(macAccountProvider) == null
              ? '登录 SubTrack'
              : 'SubTrack 账号',
          onAction: () => context.push(Routes.macAccount),
        );
      }
      return const SyncStatusCard(
        title: '仅本地模式',
        subtitle: '此版本未配置云同步，数据保存在本机。',
        tone: SyncCardTone.neutral,
        icon: Icons.phone_iphone_rounded,
      );
    }
    if (state is SyncSignedOut) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pending > 0)
            SyncStatusCard(
              title: '$pending 项更改待同步',
              subtitle: '已保存在本机',
              icon: Icons.cloud_upload_outlined,
              tone: SyncCardTone.neutral,
            ),
          if (preview != null)
            AppButton.primary(
              key: const ValueKey('simulate_connect'),
              label: '开始模拟同步',
              expand: true,
              large: true,
              loading: _connecting,
              onPressed: _connecting
                  ? null
                  : () async {
                      setState(() => _connecting = true);
                      try {
                        await preview.connect();
                      } on Object {
                        if (mounted) showToast(context, '模拟同步未完成');
                      } finally {
                        if (mounted) setState(() => _connecting = false);
                      }
                    },
            )
          else if (!AppEnv.localTrial)
            const OtpLoginSection(),
        ],
      );
    }
    final status = switch (state) {
      SyncIdle() => pending > 0 ? '待同步' : '已同步',
      SyncSyncing() => '正在同步…',
      SyncOffline() => '离线',
      SyncError() => '同步失败',
      SyncCloudUnavailable() => '云端暂时不可用',
      _ => '未登录',
    };
    return SignedInSyncSection(
      email: state.email!,
      statusText: status,
      lastSyncedText: formatLastSyncedDetail(state.lastSyncedAt, now),
      syncing: state is SyncSyncing,
      signingOut: _signingOut,
      offline: state is SyncOffline,
      cloudUnavailable: state is SyncCloudUnavailable,
      errorMessage: state is SyncError ? state.message : null,
      pending: pending,
      preview: preview != null,
      onSyncNow: _syncNow,
      onSignOut: _confirmSignOut,
    );
  }
}
