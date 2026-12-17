import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../domain/entities/read_status.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../shared/widgets/app_banner.dart';
import '../../settings/reminder_controller.dart';
import '../../settings/sync_error_copy.dart';
import '../home_controller.dart';

/// Page-top banners (docs/design/04 §1 point 2, 02 §10): notifications
/// off, accounts needing re-login, sync failures / cloud unavailable.
class HomeBanners extends ConsumerWidget {
  const HomeBanners({super.key, required this.views, this.onOpenPlatform});

  final List<SubscriptionView> views;
  final void Function(String platformId)? onOpenPlatform;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final permission = ref.watch(notificationPermissionProvider);
    final sync = ref.watch(syncStateProvider).value;
    final needsLogin = {
      for (final v in views)
        if (v.account.readStatus == ReadStatus.needsLogin) v.account.id: v,
    }.values.toList();

    final banners = <Widget>[
      if (permission == false)
        AppBanner(
          icon: Icons.notifications_off_rounded,
          message: '通知已关闭，你将收不到到期提醒',
          actionLabel: '去开启',
          onAction: () => context.push(Routes.reminderSettings),
        ),
      if (needsLogin.isNotEmpty)
        AppBanner(
          icon: Icons.login_rounded,
          message: '${needsLogin.length} 个账号需要重新登录',
          actionLabel: '查看',
          onAction: onOpenPlatform == null
              ? null
              : () => onOpenPlatform!(needsLogin.first.platform.id),
        ),
      if (sync case SyncError(:final message))
        AppBanner(
          tone: BannerTone.danger,
          message: message.trim().isEmpty
              ? defaultSyncErrorMessage
              : '同步失败：${message.trim()}',
          actionLabel: '重试',
          onAction: () => ref.read(syncServiceProvider).syncNow(),
        ),
      if (sync is SyncOffline)
        AppBanner(
          tone: BannerTone.neutral,
          icon: Icons.wifi_off_rounded,
          message: '离线 · 修改会在联网后同步',
          actionLabel: '重试',
          onAction: () => ref.read(syncServiceProvider).syncNow(),
        ),
      if (sync is SyncCloudUnavailable)
        AppBanner(
          tone: BannerTone.neutral,
          message: '云端暂时不可用 · 修改会在恢复后同步',
          actionLabel: '重试',
          onAction: () => ref.read(syncServiceProvider).syncNow(),
        ),
    ];
    if (banners.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: t.space.s4),
      child: Column(
        children: [
          for (var i = 0; i < banners.length; i++) ...[
            if (i > 0) SizedBox(height: t.space.s2),
            banners[i],
          ],
        ],
      ),
    );
  }
}
