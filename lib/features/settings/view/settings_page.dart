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
import '../../../shared/widgets/toast.dart';
import '../../accounts/accounts_controller.dart';
import '../../home/home_controller.dart';
import '../rule_status_format.dart';
import '../sync_format.dart';

/// Settings (docs/design/04 §7): reminders, cloud sync & account, appearance,
/// local saved logins, about (app version + reader rule versions & OTA check).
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
                GroupedSection(
                  title: '登录与隐私',
                  footer: '平台登录信息与 Cookie 仅保存在本机，可随时按账号清除。',
                  children: [
                    FormRow(
                      leading: Icon(
                        Icons.lock_outline_rounded,
                        color: t.colors.accent,
                      ),
                      label: '已保存的登录（仅本机）',
                      showChevron: true,
                      onTap: () => context.push(Routes.savedLogins),
                    ),
                  ],
                ),
                const _AboutSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutSection extends ConsumerStatefulWidget {
  const _AboutSection();

  @override
  ConsumerState<_AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends ConsumerState<_AboutSection> {
  bool _checking = false;

  Future<void> _checkUpdates() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final report = await ref.read(checkRuleUpdatesProvider)();
      if (!mounted) return;
      showToast(context, describeRuleRefreshReport(report));
    } on Object {
      if (!mounted) return;
      showToast(context, '检查规则更新失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ruleStatus = ref.watch(ruleStoreStatusProvider);
    final platforms = ref.watch(platformsProvider).value ?? const [];
    final now = ref.watch(clockProvider).now();

    final versionsValue = switch (ruleStatus) {
      AsyncValue(:final value?) => formatRuleVersions(
        value,
        platforms: platforms,
      ),
      AsyncError() => '读取失败',
      _ => '加载中…',
    };
    final lastCheckedValue = switch (ruleStatus) {
      AsyncValue(:final value?) => formatRuleLastChecked(
        value.lastCheckedAt,
        now,
      ),
      AsyncError() => '—',
      _ => '加载中…',
    };

    return GroupedSection(
      title: '关于',
      children: [
        const FormRow(label: 'SubTrack', value: '0.1.0'),
        FormRow(label: '读取规则版本', value: versionsValue),
        FormRow(label: '上次检查规则', value: lastCheckedValue),
        FormRow(
          key: const ValueKey('settings_check_rule_updates_row'),
          label: _checking ? '正在检查规则更新…' : '检查规则更新',
          labelColor: _checking ? t.colors.textSecondary : t.colors.accent,
          trailing: _checking
              ? SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: t.colors.accent,
                  ),
                )
              : null,
          onTap: _checking ? null : _checkUpdates,
        ),
      ],
    );
  }
}
