import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/appearance.dart';
import '../../../app/di.dart';
import '../../../app/env.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/app_update_models.dart';
import '../../../data/repositories/app_update_state.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../domain/entities/appearance_settings.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/spring_expander.dart';
import '../../../shared/widgets/spring_segmented_control.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../../shared/widgets/toast.dart';
import '../../accounts/accounts_controller.dart';
import '../../home/home_controller.dart';
import '../rule_status_format.dart';
import '../sync_format.dart';
import 'app_update_dialog.dart';

/// Settings (V2): reminders, cloud sync & account, 4-state appearance
/// (深色 / 浅色 / 跟随系统 / 定时 bound to [appearanceSettingsControllerProvider]),
/// 3-section local saved logins, about (app version + 3-source app updater +
/// reader rule versions & OTA check).
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final appearanceSettings = ref.watch(appearanceSettingsControllerProvider);
    final resolvedTheme = ref.watch(appearanceProvider);
    final syncState = ref.watch(syncStateProvider).value;
    final now = ref.watch(clockProvider).now();
    final (syncIcon, syncIconColor, syncValue) = switch (syncState) {
      null => (Icons.cloud_outlined, t.colors.textSecondary, ''),
      SyncNotConfigured() => (
        Icons.phone_iphone_rounded,
        t.colors.textSecondary,
        '未配置，仅本地使用',
      ),
      SyncSignedOut() => (Icons.cloud_outlined, t.colors.textSecondary, '未登录'),
      SyncIdle(:final lastSyncedAt) => (
        Icons.cloud_done_outlined,
        t.colors.okFg,
        formatLastSyncedCompact(lastSyncedAt, now),
      ),
      SyncSyncing() => (Icons.sync_rounded, t.colors.textPrimary, '正在同步…'),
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
                        color: t.colors.textSecondary,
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
                        labelColor: t.colors.textPrimary,
                        onTap: () => ref.read(syncServiceProvider).syncNow(),
                      ),
                  ],
                ),
                _AppearanceSection(
                  settings: appearanceSettings,
                  resolvedTheme: resolvedTheme,
                ),
                GroupedSection(
                  title: '登录与隐私',
                  footer: '网页登录会话、钥匙串自动填充密码与直连凭据均仅保存在本机，可随时清除。',
                  children: [
                    FormRow(
                      leading: Icon(
                        Icons.lock_outline_rounded,
                        color: t.colors.textSecondary,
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

int _stepScheduleHour(
  int currentHour,
  int delta, {
  required int forbiddenHour,
}) {
  var next = (currentHour + delta) % 24;
  if (next < 0) next += 24;
  if (next == forbiddenHour) {
    next = (next + (delta >= 0 ? 1 : -1)) % 24;
    if (next < 0) next += 24;
  }
  return next;
}

class _AppearanceSection extends ConsumerWidget {
  const _AppearanceSection({
    required this.settings,
    required this.resolvedTheme,
  });

  final AppearanceSettings settings;
  final ThemeMode resolvedTheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final c = t.colors;
    final controller = ref.read(appearanceSettingsControllerProvider.notifier);
    final isScheduled = settings.mode == AppAppearanceMode.scheduled;
    final dayHour = settings.dayStartMinutes ~/ 60;
    final dayMinute = settings.dayStartMinutes % 60;
    final nightHour = settings.dayEndMinutes ~/ 60;
    final nightMinute = settings.dayEndMinutes % 60;
    final dayLabel = formatTimeOfDay(dayHour, dayMinute);
    final nightLabel = formatTimeOfDay(nightHour, nightMinute);
    final activeLabel = resolvedTheme == ThemeMode.light ? '浅色' : '深色';

    return GroupedSection(
      title: '外观',
      footer: isScheduled
          ? '当前生效：$activeLabel · $dayLabel–$nightLabel 浅色，其余时间深色'
          : '默认采用 Obsidian 深色专业界面，可随时切换浅色、跟随系统或按时间自动切换。',
      children: [
        Padding(
          padding: EdgeInsets.all(t.space.s3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SpringSegmentedControl<AppAppearanceMode>(
                semanticLabel: '外观',
                items: const [
                  SpringSegmentItem(value: AppAppearanceMode.dark, label: '深色'),
                  SpringSegmentItem(
                    value: AppAppearanceMode.light,
                    label: '浅色',
                  ),
                  SpringSegmentItem(
                    value: AppAppearanceMode.system,
                    label: '跟随系统',
                  ),
                  SpringSegmentItem(
                    value: AppAppearanceMode.scheduled,
                    label: '定时',
                  ),
                ],
                selected: settings.mode,
                onChanged: controller.setMode,
              ),
              SpringExpander(
                expanded: isScheduled,
                child: Padding(
                  padding: EdgeInsets.only(top: t.space.s3),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: t.space.s3,
                      vertical: t.space.s2 + 2,
                    ),
                    decoration: BoxDecoration(
                      color: c.bgSubtle,
                      borderRadius: BorderRadius.circular(t.radius.sm),
                      border: Border.all(color: c.borderHairline),
                    ),
                    child: Column(
                      children: [
                        _HourStepperRow(
                          label: '日间浅色起点',
                          hour: dayHour,
                          minute: dayMinute,
                          decKey: const ValueKey('appearance_day_dec'),
                          incKey: const ValueKey('appearance_day_inc'),
                          decTooltip: '日间起点减 1 小时',
                          incTooltip: '日间起点加 1 小时',
                          onStep: (delta) {
                            final nextDayHour = _stepScheduleHour(
                              dayHour,
                              delta,
                              forbiddenHour: nightHour,
                            );
                            controller.setSchedule(
                              dayStartMinutes: nextDayHour * 60 + dayMinute,
                              dayEndMinutes: settings.dayEndMinutes,
                            );
                          },
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: t.space.s2),
                          child: const Divider(),
                        ),
                        _HourStepperRow(
                          label: '夜间深色起点',
                          hour: nightHour,
                          minute: nightMinute,
                          decKey: const ValueKey('appearance_night_dec'),
                          incKey: const ValueKey('appearance_night_inc'),
                          decTooltip: '夜间起点减 1 小时',
                          incTooltip: '夜间起点加 1 小时',
                          onStep: (delta) {
                            final nextNightHour = _stepScheduleHour(
                              nightHour,
                              delta,
                              forbiddenHour: dayHour,
                            );
                            controller.setSchedule(
                              dayStartMinutes: settings.dayStartMinutes,
                              dayEndMinutes: nextNightHour * 60 + nightMinute,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HourStepperRow extends StatelessWidget {
  const _HourStepperRow({
    required this.label,
    required this.hour,
    required this.minute,
    required this.decKey,
    required this.incKey,
    required this.decTooltip,
    required this.incTooltip,
    required this.onStep,
  });

  final String label;
  final int hour;
  final int minute;
  final Key decKey;
  final Key incKey;
  final String decTooltip;
  final String incTooltip;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: t.text.subhead.copyWith(color: c.textSecondary),
          ),
        ),
        _StepIconButton(
          key: decKey,
          icon: Icons.remove_rounded,
          tooltip: decTooltip,
          onTap: () => onStep(-1),
        ),
        SizedBox(
          width: 56,
          child: Text(
            formatTimeOfDay(hour, minute),
            textAlign: TextAlign.center,
            style: t.text.headline.tabular.copyWith(color: c.textPrimary),
          ),
        ),
        _StepIconButton(
          key: incKey,
          icon: Icons.add_rounded,
          tooltip: incTooltip,
          onTap: () => onStep(1),
        ),
      ],
    );
  }
}

class _StepIconButton extends StatelessWidget {
  const _StepIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: TactileScale(
          child: Material(
            color: c.bgSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
              side: BorderSide(color: c.borderDefault),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              hoverColor: c.bgHover,
              child: SizedBox(
                width: 28,
                height: 28,
                child: Icon(icon, size: 15, color: c.textPrimary),
              ),
            ),
          ),
        ),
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
  bool _checkingRules = false;
  bool _checkingApp = false;

  Future<void> _checkRuleUpdates() async {
    if (_checkingRules) return;
    setState(() => _checkingRules = true);
    try {
      final report = await ref.read(checkRuleUpdatesProvider)();
      if (!mounted) return;
      showToast(context, describeRuleRefreshReport(report));
    } on Object {
      if (!mounted) return;
      showToast(context, '检查规则更新失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _checkingRules = false);
    }
  }

  Future<void> _onTapAppUpdate(AppUpdateState current) async {
    if (_checkingApp) return;
    // If an update is already available / downloading / verifying / ready, open
    // the frosted-glass modal directly so the user sees progress or actions.
    if (current is AppUpdateStateAvailable ||
        current is AppUpdateDownloading ||
        current is AppUpdateVerifying ||
        current is AppUpdateReadyToInstall) {
      final forced =
          current is AppUpdateStateAvailable && current.isForceUpdate;
      await showAppUpdateDialog(context, isForceUpdate: forced);
      return;
    }

    setState(() => _checkingApp = true);
    AppUpdateCheckResult result;
    try {
      result = await ref
          .read(multiSourceUpdaterProvider)
          .checkAppUpdate(force: true);
    } on Object {
      if (!mounted) return;
      setState(() => _checkingApp = false);
      showToast(context, '检查应用更新失败，请稍后重试');
      return;
    }
    if (!mounted) return;
    setState(() => _checkingApp = false);
    switch (result) {
      case AppUpdateAvailable(:final isForceUpdate):
        await showAppUpdateDialog(context, isForceUpdate: isForceUpdate);
      case AppUpdateUpToDate(:final source):
        showToast(context, '当前已是最新版本（${updateSourceLabel(source)}）');
      case AppUpdateSkipped(:final reason):
        showToast(
          context,
          reason == 'fake_data' ? '当前为演示模式，暂不检查在线更新' : '暂时跳过更新检查',
        );
      case AppUpdateCheckFailed(:final message):
        showToast(context, message.isEmpty ? '检查应用更新失败，请稍后重试' : message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final ruleStatus = ref.watch(ruleStoreStatusProvider);
    final platforms = ref.watch(platformsProvider).value ?? const [];
    final now = ref.watch(clockProvider).now();
    final updater = ref.watch(multiSourceUpdaterProvider);
    final updateState =
        ref.watch(appUpdateStateProvider).value ?? updater.currentState;
    final appBusy =
        _checkingApp ||
        updateState is AppUpdateChecking ||
        updateState is AppUpdateVerifying;
    final hasActionableUpdate =
        updateState is AppUpdateStateAvailable ||
        updateState is AppUpdateDownloading ||
        updateState is AppUpdateReadyToInstall;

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
      footer: '应用与规则更新优先走 CNB → Gitee → GitHub 三源校验分发。',
      children: [
        const FormRow(
          label: 'SubTrack',
          value: 'v${AppEnv.appVersion} (${AppEnv.appBuildNumber})',
        ),
        FormRow(
          key: const ValueKey('settings_check_app_update_row'),
          label: '检查应用更新',
          value: describeAppUpdateState(updateState),
          labelColor: appBusy ? c.textSecondary : c.textPrimary,
          showChevron: hasActionableUpdate && !appBusy,
          trailing: appBusy
              ? SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.accent,
                  ),
                )
              : null,
          onTap: appBusy ? null : () => _onTapAppUpdate(updateState),
        ),
        FormRow(label: '读取规则版本', value: versionsValue),
        FormRow(label: '上次检查规则', value: lastCheckedValue),
        FormRow(
          key: const ValueKey('settings_check_rule_updates_row'),
          label: _checkingRules ? '正在检查规则更新…' : '检查规则更新',
          labelColor: _checkingRules ? c.textSecondary : c.textPrimary,
          trailing: _checkingRules
              ? SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.accent,
                  ),
                )
              : null,
          onTap: _checkingRules ? null : _checkRuleUpdates,
        ),
      ],
    );
  }
}
