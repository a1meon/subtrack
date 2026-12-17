import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/local_only_badge.dart';
import '../sync_error_copy.dart';
import 'sync_status_card.dart';

/// Signed-in cloud sync status and controls (docs/design/04 §7, F6).
class SignedInSyncSection extends StatelessWidget {
  const SignedInSyncSection({
    super.key,
    required this.email,
    required this.statusText,
    required this.lastSyncedText,
    required this.syncing,
    required this.signingOut,
    required this.onSyncNow,
    required this.onSignOut,
    this.errorMessage,
    this.offline = false,
    this.cloudUnavailable = false,
  });

  final String email;
  final String statusText;
  final String lastSyncedText;
  final bool syncing;
  final bool signingOut;
  final String? errorMessage;
  final bool offline;
  final bool cloudUnavailable;
  final VoidCallback onSyncNow;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final busy = syncing || signingOut;
    final statusCard = _buildStatusCard(busy);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        statusCard,
        SizedBox(height: t.space.s5),
        GroupedSection(
          title: '云同步账户',
          footer: '云端只同步你的订阅记录与自建平台，平台登录信息和 Cookie 仅存本机。',
          children: [
            FormRow(label: '当前邮箱', value: email),
            FormRow(label: '同步状态', value: statusText),
            FormRow(label: '上次同步', value: lastSyncedText),
          ],
        ),
        if (t.isDesktop)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: t.space.s3,
            runSpacing: t.space.s2,
            children: [
              AppButton(
                key: const ValueKey('sync_sign_out_button'),
                label: '退出登录',
                variant: AppButtonVariant.destructive,
                loading: signingOut,
                onPressed: busy ? null : onSignOut,
              ),
              AppButton.primary(
                key: const ValueKey('sync_now_button'),
                label: '立即同步',
                icon: Icons.sync_rounded,
                loading: syncing,
                onPressed: busy ? null : onSyncNow,
              ),
            ],
          )
        else ...[
          AppButton.primary(
            key: const ValueKey('sync_now_button'),
            label: '立即同步',
            icon: Icons.sync_rounded,
            loading: syncing,
            large: true,
            expand: true,
            onPressed: busy ? null : onSyncNow,
          ),
          SizedBox(height: t.space.s3),
          AppButton(
            key: const ValueKey('sync_sign_out_button'),
            label: '退出登录',
            variant: AppButtonVariant.destructive,
            loading: signingOut,
            expand: true,
            onPressed: busy ? null : onSignOut,
          ),
        ],
        SizedBox(height: t.space.s4),
        const LocalOnlyBadge(filled: true),
      ],
    );
  }

  SyncStatusCard _buildStatusCard(bool busy) {
    if (syncing) {
      return const SyncStatusCard(
        title: '正在同步…',
        subtitle: '正在与云端同步你的订阅记录，请稍候。',
        tone: SyncCardTone.accent,
        icon: Icons.sync_rounded,
        spinning: true,
      );
    }
    if (errorMessage != null) {
      return SyncStatusCard(
        title: '同步失败',
        subtitle: resolveSyncErrorMessage(errorMessage),
        tone: SyncCardTone.danger,
        icon: Icons.error_outline_rounded,
        actionLabel: '重试同步',
        onAction: busy ? null : onSyncNow,
      );
    }
    if (offline) {
      return SyncStatusCard(
        title: '离线',
        subtitle: '当前无网络连接，修改会保存在本机并在联网后自动同步。',
        tone: SyncCardTone.neutral,
        icon: Icons.wifi_off_rounded,
        actionLabel: '重新尝试',
        onAction: busy ? null : onSyncNow,
      );
    }
    if (cloudUnavailable) {
      return SyncStatusCard(
        title: '云端暂时不可用',
        subtitle: '云端服务暂时无法连接，修改已保存在本机，恢复后将自动同步。',
        tone: SyncCardTone.warning,
        icon: Icons.cloud_off_rounded,
        actionLabel: '重试连接',
        onAction: busy ? null : onSyncNow,
      );
    }
    return SyncStatusCard(
      title: '已同步',
      subtitle: '上次同步：$lastSyncedText',
      tone: SyncCardTone.ok,
      icon: Icons.cloud_done_outlined,
    );
  }
}
