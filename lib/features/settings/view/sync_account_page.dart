import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/local_only_badge.dart';
import '../../../shared/widgets/toast.dart';
import '../../home/home_controller.dart';
import '../sync_format.dart';
import 'otp_login_section.dart';
import 'signed_in_sync_section.dart';
import 'sync_status_card.dart';

/// Sign-out confirmation copy (docs/architecture.md §16.12).
const syncSignOutConfirmMessage =
    '退出后，本机的订阅记录会保留，可以继续在这台设备上使用。'
    '云端数据不会删除，尚未同步的修改会在你下次登录后同步。';

/// Cloud sync & email OTP login page (docs/design/04 §7, F6).
class SyncAccountPage extends ConsumerStatefulWidget {
  const SyncAccountPage({super.key});

  @override
  ConsumerState<SyncAccountPage> createState() => _SyncAccountPageState();
}

class _SyncAccountPageState extends ConsumerState<SyncAccountPage> {
  bool _signingOut = false;

  Future<void> _syncNow() async {
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<void> _confirmSignOut() async {
    if (_signingOut) return;
    final confirmed = await showConfirmDialog(
      context,
      title: '退出云同步？',
      message: syncSignOutConfirmMessage,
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
    final now = ref.watch(clockProvider).now();

    return Scaffold(
      appBar: AppBar(title: const Text('同步与账户')),
      body: switch (asyncState) {
        AsyncValue(:final value?) => ListView(
          padding: EdgeInsets.all(t.isDesktop ? t.space.s6 : t.space.s4),
          children: [
            ContentWidth(
              maxWidth: t.isDesktop ? 560 : null,
              child: _buildContent(value, now),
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

  Widget _buildContent(SyncState state, DateTime now) {
    final t = context.tokens;
    return switch (state) {
      SyncNotConfigured() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SyncStatusCard(
            title: '未配置，仅本地使用',
            subtitle: '当前未配置云同步服务，你的订阅记录与提醒均保存在本机，所有本地功能均可正常使用。',
            tone: SyncCardTone.neutral,
            icon: Icons.phone_iphone_rounded,
          ),
          SizedBox(height: t.space.s5),
          const GroupedSection(
            title: '同步与账户',
            footer: '配置云同步服务后，可使用邮箱验证码登录并在你的多台设备间同步订阅记录。',
            children: [FormRow(label: '当前状态', value: '未配置，仅本地使用')],
          ),
          const LocalOnlyBadge(filled: true),
        ],
      ),
      SyncSignedOut() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SyncStatusCard(
            title: '未登录 · 仅存本机',
            subtitle: '未登录时所有功能均可在本机正常使用。登录后可在你的多台设备间同步订阅记录，平台登录信息不会上传。',
            tone: SyncCardTone.neutral,
            icon: Icons.cloud_off_outlined,
          ),
          SizedBox(height: t.space.s5),
          const OtpLoginSection(),
          SizedBox(height: t.space.s4),
          const LocalOnlyBadge(filled: true),
        ],
      ),
      SyncIdle(:final email, :final lastSyncedAt) => SignedInSyncSection(
        email: email,
        statusText: '已同步',
        lastSyncedText: formatLastSyncedDetail(lastSyncedAt, now),
        syncing: false,
        signingOut: _signingOut,
        onSyncNow: _syncNow,
        onSignOut: _confirmSignOut,
      ),
      SyncSyncing(:final email, :final lastSyncedAt) => SignedInSyncSection(
        email: email,
        statusText: '正在同步…',
        lastSyncedText: formatLastSyncedDetail(lastSyncedAt, now),
        syncing: true,
        signingOut: _signingOut,
        onSyncNow: _syncNow,
        onSignOut: _confirmSignOut,
      ),
      SyncOffline(:final email, :final lastSyncedAt) => SignedInSyncSection(
        email: email,
        statusText: '离线',
        lastSyncedText: formatLastSyncedDetail(lastSyncedAt, now),
        syncing: false,
        signingOut: _signingOut,
        offline: true,
        onSyncNow: _syncNow,
        onSignOut: _confirmSignOut,
      ),
      SyncError(:final email, :final message, :final lastSyncedAt) =>
        SignedInSyncSection(
          email: email,
          statusText: '同步失败',
          lastSyncedText: formatLastSyncedDetail(lastSyncedAt, now),
          syncing: false,
          signingOut: _signingOut,
          errorMessage: message,
          onSyncNow: _syncNow,
          onSignOut: _confirmSignOut,
        ),
      SyncCloudUnavailable(:final email, :final lastSyncedAt) =>
        SignedInSyncSection(
          email: email,
          statusText: '云端暂时不可用',
          lastSyncedText: formatLastSyncedDetail(lastSyncedAt, now),
          syncing: false,
          signingOut: _signingOut,
          cloudUnavailable: true,
          onSyncNow: _syncNow,
          onSignOut: _confirmSignOut,
        ),
    };
  }
}
