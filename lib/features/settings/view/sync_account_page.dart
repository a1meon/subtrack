import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/toast.dart';
import '../../home/home_controller.dart';
import '../sync_format.dart';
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
      appBar: AppBar(title: const Text('云同步')),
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
    return switch (state) {
      SyncNotConfigured() => const SyncStatusCard(
        title: '仅本地模式',
        tone: SyncCardTone.neutral,
        icon: Icons.phone_iphone_rounded,
      ),
      SyncSignedOut() => const OtpLoginSection(),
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
