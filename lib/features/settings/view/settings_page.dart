import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/appearance.dart';
import '../../../app/di.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_segmented.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../home/home_controller.dart';
import '../sync_format.dart';

/// Settings (docs/design/04 §7): reminders, cloud sync & account, appearance,
/// about.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final mode = ref.watch(appearanceProvider);
    final syncState = ref.watch(syncStateProvider).value;
    final now = ref.watch(clockProvider).now();
    final (syncIcon, syncIconColor, syncValue) = switch (syncState) {
      null => (Icons.cloud_outlined, t.colors.accent, ''),
      SyncNotConfigured() => (
        Icons.phone_iphone_rounded,
        t.colors.textSecondary,
        '未配置，仅本地使用',
      ),
      SyncSignedOut() => (Icons.cloud_outlined, t.colors.accent, '未登录'),
      SyncIdle(:final lastSyncedAt) => (
        Icons.cloud_done_outlined,
        t.colors.okFg,
        formatLastSyncedCompact(lastSyncedAt, now),
      ),
      SyncSyncing() => (Icons.sync_rounded, t.colors.accent, '正在同步…'),
      SyncOffline() => (Icons.wifi_off_rounded, t.colors.textSecondary, '离线'),
      SyncError() => (Icons.error_outline_rounded, t.colors.dangerFg, '同步失败'),
      SyncCloudUnavailable() => (
        Icons.cloud_off_rounded,
        t.colors.warningFg,
        '云端不可用',
      ),
    };
    final syncFooter = syncState is SyncNotConfigured
        ? '当前未配置云同步服务，订阅与提醒数据均保存在本机。'
        : '登录后可在你的设备间同步订阅记录，平台登录信息不会同步。';
    final signedInEmail = syncState?.email;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: EdgeInsets.all(t.isDesktop ? t.space.s6 : t.space.s4),
        children: [
          ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GroupedSection(
                  children: [
                    FormRow(
                      leading: Icon(
                        Icons.notifications_none_rounded,
                        color: t.colors.accent,
                      ),
                      label: '提醒',
                      showChevron: true,
                      onTap: () => context.push(Routes.reminderSettings),
                    ),
                  ],
                ),
                GroupedSection(
                  title: '同步与账户',
                  footer: syncFooter,
                  children: [
                    FormRow(
                      leading: Icon(syncIcon, color: syncIconColor),
                      label: '云同步',
                      value: syncValue,
                      showChevron: true,
                      onTap: () => context.push(Routes.syncSettings),
                    ),
                    if (signedInEmail != null)
                      FormRow(
                        label: '当前邮箱',
                        value: signedInEmail,
                        onTap: () => context.push(Routes.syncSettings),
                      ),
                    if (syncState is SyncError)
                      FormRow(
                        label: '重试同步',
                        labelColor: t.colors.accent,
                        onTap: () => ref.read(syncServiceProvider).syncNow(),
                      ),
                  ],
                ),
                GroupedSection(
                  title: '外观',
                  children: [
                    Padding(
                      padding: EdgeInsets.all(t.space.s3),
                      child: AppSegmented<ThemeMode>(
                        semanticLabel: '外观',
                        segments: const [
                          (ThemeMode.system, '跟随系统'),
                          (ThemeMode.light, '浅色'),
                          (ThemeMode.dark, '深色'),
                        ],
                        selected: mode,
                        onChanged: ref.read(appearanceProvider.notifier).set,
                      ),
                    ),
                  ],
                ),
                const GroupedSection(
                  title: '关于',
                  children: [FormRow(label: 'SubTrack', value: '0.1.0')],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
