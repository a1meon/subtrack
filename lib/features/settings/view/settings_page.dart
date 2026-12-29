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
import '../../../data/repositories/credential_vault.dart';
import '../../../data/repositories/sync_state.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/appearance_settings.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/read_status.dart';
import '../../../domain/entities/reminder_settings.dart';
import '../../../shared/format.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/spring_expander.dart';
import '../../../shared/widgets/spring_segmented_control.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../../shared/widgets/toast.dart';
import '../../../standalone/mac_email_auth.dart';
import '../../accounts/accounts_controller.dart';
import '../../home/home_controller.dart';
import '../reminder_controller.dart';
import '../rule_status_format.dart';
import 'app_update_dialog.dart';

/// Settings (V2.2): 3 frameless hairline-separated sections: 偏好 / 账户与隐私 / 关于.
/// When [embedded] is true (phone bottom navigation tab), renders a clean top
/// title without a back arrow.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final c = t.colors;
    final appearanceSettings = ref.watch(appearanceSettingsControllerProvider);
    final reminderSettings = ref.watch(reminderSettingsProvider).value;
    final syncState = ref.watch(syncStateProvider).value;
    final pending = ref.watch(pendingChangesProvider).value ?? 0;
    final signedInEmail = syncState?.email;

    final (
      syncIcon,
      syncIconColor,
      syncValue,
      syncValueColor,
    ) = switch (syncState) {
      null => (Icons.cloud_outlined, c.textSecondary, '', null),
      SyncNotConfigured() => (
        Icons.cloud_outlined,
        c.textSecondary,
        AppEnv.hasSupabase ? '未连接' : '仅本地',
        null,
      ),
      SyncSignedOut() => (Icons.cloud_outlined, c.textSecondary, '未登录', null),
      SyncIdle() when pending > 0 => (
        Icons.cloud_upload_outlined,
        c.warningFg,
        '待同步 $pending',
        c.warningFg,
      ),
      SyncIdle() => (
        Icons.cloud_done_outlined,
        c.textSecondary,
        signedInEmail ?? '已同步',
        null,
      ),
      SyncSyncing() => (Icons.sync_rounded, c.textPrimary, '正在同步…', null),
      SyncOffline() => (Icons.wifi_off_rounded, c.textSecondary, '离线', null),
      SyncError() => (
        Icons.error_outline_rounded,
        c.dangerFg,
        '同步失败',
        c.dangerFg,
      ),
      SyncCloudUnavailable() => (
        Icons.cloud_off_rounded,
        c.warningFg,
        '云端不可用',
        c.warningFg,
      ),
    };

    final reminderSummary = reminderSettings == null
        ? ''
        : formatReminderSummary(reminderSettings);

    final list = ListView(
      padding: t.isDesktop
          ? EdgeInsets.symmetric(horizontal: t.space.s8, vertical: t.space.s6)
          : EdgeInsets.fromLTRB(t.space.s5, t.space.s3, t.space.s5, t.space.s6),
      children: [
        ContentWidth(
          maxWidth: t.isDesktop ? 540 : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GroupedSection(
                title: '偏好',
                children: [
                  _AppearanceRow(settings: appearanceSettings),
                  if (!AppEnv.localTrial || AppEnv.standalonePhone)
                    FormRow(
                      leading: Icon(
                        Icons.notifications_none_rounded,
                        size: 18,
                        color: c.textSecondary,
                      ),
                      label: '到期提醒',
                      value: reminderSummary,
                      showChevron: true,
                      onTap: () => context.push(Routes.reminderSettings),
                    ),
                ],
              ),
              GroupedSection(
                title: '账户与隐私',
                dividerInset: 30,
                children: [
                  if (macLoginEnabled)
                    FormRow(
                      leading: const Icon(
                        Icons.account_circle_outlined,
                        size: 18,
                      ),
                      label: 'SubTrack 账号',
                      value: ref.watch(macAccountProvider) == null
                          ? '邮箱登录'
                          : '已登录',
                      showChevron: true,
                      onTap: () => context.push(Routes.macAccount),
                    ),
                  FormRow(
                    leading: Icon(syncIcon, size: 18, color: syncIconColor),
                    label: AppEnv.localTrial && !AppEnv.standalonePhone
                        ? '云同步 · 模拟'
                        : '云同步',
                    value: syncValue,
                    valueColor: syncValueColor,
                    showChevron: true,
                    onTap: () => context.push(Routes.syncSettings),
                  ),
                  if (!AppEnv.manualEntryOnly) const _SavedLoginsEntryRow(),
                ],
              ),
              if (AppEnv.standalone)
                GroupedSection(
                  title: '关于',
                  children: [
                    FormRow(
                      label: '数据保存位置',
                      value: AppEnv.standalonePhone
                          ? '这台 iPhone'
                          : syncState?.email != null
                          ? '这台 Mac 和云端'
                          : '这台 Mac',
                    ),
                    const FormRow(
                      label: '版本',
                      value: '${AppEnv.appVersion} (${AppEnv.appBuildNumber})',
                    ),
                  ],
                )
              else if (AppEnv.localTrial)
                const GroupedSection(
                  title: '本地测试版',
                  children: [
                    FormRow(label: '数据保存位置', value: '仅在此 iPhone'),
                    FormRow(label: '版本', value: AppEnv.appVersion),
                  ],
                )
              else
                const _AboutSection(),
            ],
          ),
        ),
      ],
    );

    if (embedded) {
      return SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                t.space.s5,
                t.space.s3 + 2,
                t.space.s5,
                t.space.s2,
              ),
              child: Semantics(
                header: true,
                child: Text('设置', style: t.text.largeTitle),
              ),
            ),
            Expanded(child: list),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: list,
    );
  }
}

/// Concise reminder summary for Settings › 偏好 › 到期提醒, e.g.
/// `3天、1天前 · 09:00` or `已关闭`.
String formatReminderSummary(ReminderSettings settings) {
  if (settings.offsets.isEmpty) return '已关闭';
  final sorted = [...settings.offsets]..sort((a, b) => b.compareTo(a));
  final positive = sorted.where((d) => d > 0).toList();
  final hasDueDay = sorted.contains(0);
  final parts = <String>[
    if (positive.isNotEmpty) '${positive.map((d) => '$d天').join('、')}前',
    if (hasDueDay) '当天',
  ];
  return '${parts.join('、')} · ${formatTimeOfDay(settings.hour, settings.minute)}';
}

class _SavedLoginsEntryRow extends ConsumerWidget {
  const _SavedLoginsEntryRow();

  Future<int> _countDirectSecrets(
    WidgetRef ref,
    List<(Platform, List<Account>)> directPlatformAccounts,
  ) async {
    final vault = ref.read(directSecretVaultProvider);
    var count = 0;
    for (final (platform, accounts) in directPlatformAccounts) {
      final channel = directSecretChannelFor(platform);
      if (channel == null) continue;
      for (final account in accounts) {
        final raw = await vault.readSecret(
          accountId: account.id,
          channel: channel.wireValue,
        );
        if (raw != null && raw.trim().isNotEmpty) count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens.colors;
    final platforms = ref.watch(platformsProvider).value ?? const <Platform>[];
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

    final accountsByPlatform = <String, List<Account>>{
      for (final p in watchedPlatforms)
        p.id: ref.watch(platformAccountsProvider(p.id)).value ?? const [],
    };

    var webCount = 0;
    for (final p in readablePlatforms) {
      for (final a in accountsByPlatform[p.id] ?? const <Account>[]) {
        if (a.readStatus == ReadStatus.ok ||
            a.readStatus == ReadStatus.needsLogin ||
            a.readStatus == ReadStatus.ruleError) {
          webCount++;
        }
      }
    }

    final directPlatformAccounts = <(Platform, List<Account>)>[
      for (final p in directPlatforms)
        if ((accountsByPlatform[p.id] ?? const []).isNotEmpty)
          (p, accountsByPlatform[p.id]!),
    ];
    final directKey = [
      for (final (p, list) in directPlatformAccounts)
        '${p.id}:${list.map((a) => '${a.id}:${a.readStatus.name}').join(',')}',
    ].join('|');

    final credVault = ref.watch(credentialVaultProvider);
    return StreamBuilder<List<SavedCredentialMeta>>(
      stream: credVault.watchAll(),
      builder: (context, credSnap) {
        final credCount = credSnap.data?.length ?? 0;
        return FutureBuilder<int>(
          key: ValueKey('saved_direct_count_$directKey'),
          future: _countDirectSecrets(ref, directPlatformAccounts),
          builder: (context, directSnap) {
            final total = webCount + credCount + (directSnap.data ?? 0);
            return FormRow(
              leading: Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: c.textSecondary,
              ),
              label: '已保存的登录',
              value: total > 0 ? '$total 项' : '无',
              showChevron: true,
              onTap: () => context.push(Routes.savedLogins),
            );
          },
        );
      },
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

class _AppearanceRow extends ConsumerWidget {
  const _AppearanceRow({required this.settings});

  final AppearanceSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final controller = ref.read(appearanceSettingsControllerProvider.notifier);
    final isScheduled = settings.mode == AppAppearanceMode.scheduled;
    final dayHour = settings.dayStartMinutes ~/ 60;
    final dayMinute = settings.dayStartMinutes % 60;
    final nightHour = settings.dayEndMinutes ~/ 60;
    final nightMinute = settings.dayEndMinutes % 60;

    final segmented = SpringSegmentedControl<AppAppearanceMode>(
      semanticLabel: '外观',
      items: const [
        SpringSegmentItem(value: AppAppearanceMode.system, label: '跟随系统'),
        SpringSegmentItem(value: AppAppearanceMode.light, label: '浅色'),
        SpringSegmentItem(value: AppAppearanceMode.dark, label: '深色'),
        SpringSegmentItem(value: AppAppearanceMode.scheduled, label: '定时'),
      ],
      selected: settings.mode,
      onChanged: controller.setMode,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: t.space.s2 + 2),
          child: t.isDesktop
              ? Row(
                  children: [
                    Text('外观', style: t.text.body),
                    SizedBox(width: t.space.s4),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: segmented,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('外观', style: t.text.body),
                    SizedBox(height: t.space.s2 + 2),
                    segmented,
                  ],
                ),
        ),
        SpringExpander(
          expanded: isScheduled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(),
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
              const Divider(),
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
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.isDesktop ? 38 : 46),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s1 + 2),
        child: Row(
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
        ),
      ),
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
            color: c.bgSubtle,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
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
      case AppUpdateUpToDate():
        showToast(context, '当前已是最新版本');
      case AppUpdateSkipped():
        showToast(context, '当前已是最新版本');
      case AppUpdateCheckFailed(:final message):
        showToast(context, message.isEmpty ? '检查应用更新失败，请稍后重试' : message);
    }
  }

  String _updateRowValue(AppUpdateState state) => switch (state) {
    AppUpdateIdle() || AppUpdateStateUpToDate() => '已是最新',
    AppUpdateChecking() => '检查中…',
    AppUpdateStateAvailable() => '发现新版本',
    AppUpdateDownloading(:final progress) =>
      progress != null ? '下载中 ${(progress * 100).round()}%' : '下载中…',
    AppUpdateVerifying() => '校验中…',
    AppUpdateReadyToInstall() => '准备安装',
    AppUpdateError() => '检查失败',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final ruleStatus = ref.watch(ruleStoreStatusProvider);
    final platforms = ref.watch(platformsProvider).value ?? const [];
    final updater = ref.watch(multiSourceUpdaterProvider);
    final updateState =
        ref.watch(appUpdateStateProvider).value ?? updater.currentState;
    final appBusy =
        _checkingApp ||
        updateState is AppUpdateChecking ||
        updateState is AppUpdateVerifying;

    final rulesSummary = _checkingRules
        ? '检查中…'
        : formatSupportedAutoReadCount(platforms, status: ruleStatus.value);

    return GroupedSection(
      title: '关于',
      bottomSpacing: false,
      children: [
        const FormRow(label: '版本', value: AppEnv.appVersion),
        FormRow(
          key: const ValueKey('settings_check_rule_updates_row'),
          label: '自动读取规则',
          value: rulesSummary,
          trailing: _checkingRules
              ? SizedBox.square(
                  dimension: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.accent,
                  ),
                )
              : null,
          onTap: _checkingRules ? null : _checkRuleUpdates,
        ),
        FormRow(
          key: const ValueKey('settings_check_app_update_row'),
          label: '检查更新',
          value: appBusy ? '检查中…' : _updateRowValue(updateState),
          showChevron: !appBusy,
          trailing: appBusy
              ? SizedBox.square(
                  dimension: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.accent,
                  ),
                )
              : null,
          onTap: appBusy ? null : () => _onTapAppUpdate(updateState),
        ),
      ],
    );
  }
}
