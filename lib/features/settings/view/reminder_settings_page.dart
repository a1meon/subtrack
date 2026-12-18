import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/reminder_settings.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_banner.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/toast.dart';
import '../reminder_controller.dart';
import 'upcoming_reminders_section.dart';

/// Reminder settings (docs/design/04 §5): offsets, time of day, multi-device
/// note, "已暂停的订阅不提醒", test notification, upcoming 14 days.
/// Settings are device-level and never synced (§8).
class ReminderSettingsPage extends ConsumerWidget {
  const ReminderSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final settings = ref.watch(reminderSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('到期提醒')),
      body: switch (settings) {
        AsyncValue(:final value?) => _Body(settings: value),
        AsyncError() => EmptyState(
          icon: Icons.error_outline_rounded,
          iconColor: t.colors.dangerFg,
          title: '读取提醒设置失败',
          action: AppButton.primary(
            label: '重试',
            onPressed: () => ref.invalidate(reminderSettingsProvider),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.settings});

  final ReminderSettings settings;

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    ReminderSettings next,
  ) async {
    final service = ref.read(reminderServiceProvider);
    try {
      await service.updateSettings(next);
      await service.rescheduleAll();
    } on Object catch (_) {
      if (context.mounted) showToast(context, '保存失败，请重试');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final s = settings;
    final permission = ref.watch(notificationPermissionProvider);
    Widget offset(int days, String label) => FormRow(
      label: label,
      trailing: Switch.adaptive(
        value: s.offsets.contains(days),
        onChanged: (on) {
          final next = {...s.offsets};
          on ? next.add(days) : next.remove(days);
          _update(
            context,
            ref,
            s.copyWith(offsets: next.toList()..sort((a, b) => b - a)),
          );
        },
      ),
    );
    return ListView(
      padding: t.isDesktop
          ? EdgeInsets.symmetric(horizontal: t.space.s8, vertical: t.space.s6)
          : EdgeInsets.symmetric(horizontal: t.space.s5, vertical: t.space.s5),
      children: [
        ContentWidth(
          maxWidth: t.isDesktop ? 540 : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (permission == false) ...[
                AppBanner(
                  icon: Icons.notifications_off_rounded,
                  message: '通知已关闭，你将收不到到期提醒',
                  actionLabel: '去开启',
                  onAction: () => ref
                      .read(notificationPermissionProvider.notifier)
                      .ensure(),
                ),
                SizedBox(height: t.space.s4),
              ],
              GroupedSection(
                title: '提前提醒',
                children: [
                  offset(3, '提前 3 天'),
                  offset(1, '提前 1 天'),
                  offset(0, '到期当天'),
                  FormRow(
                    label: '提醒时间',
                    trailing: Text(
                      formatTimeOfDay(s.hour, s.minute),
                      style: t.text.body.copyWith(color: t.colors.accent),
                    ),
                    semanticLabel:
                        '提醒时间 ${formatTimeOfDay(s.hour, s.minute)}，按这台设备的时区，点按修改',
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(hour: s.hour, minute: s.minute),
                        helpText: '每天提醒时间',
                        cancelText: '取消',
                        confirmText: '确定',
                      );
                      if (picked != null && context.mounted) {
                        await _update(
                          context,
                          ref,
                          s.copyWith(hour: picked.hour, minute: picked.minute),
                        );
                      }
                    },
                  ),
                ],
              ),
              GroupedSection(
                children: [
                  FormRow(
                    label: '已暂停的订阅不提醒',
                    trailing: Switch.adaptive(
                      value: s.skipPaused,
                      onChanged: (v) =>
                          _update(context, ref, s.copyWith(skipPaused: v)),
                    ),
                  ),
                ],
              ),
              GroupedSection(
                children: [
                  FormRow(
                    label: '发送一条测试通知',
                    labelColor: t.colors.accent,
                    onTap: () async {
                      await ref
                          .read(reminderServiceProvider)
                          .sendTestNotification();
                      if (context.mounted) showToast(context, '5 秒后会收到一条测试通知');
                    },
                  ),
                  if (kDebugMode)
                    FormRow(
                      label: '调试：1 分钟后触发提醒',
                      labelColor: t.colors.accent,
                      onTap: () async {
                        await ref
                            .read(reminderServiceProvider)
                            .debugFireIn(const Duration(minutes: 1));
                        if (context.mounted) showToast(context, '1 分钟后触发');
                      },
                    ),
                ],
              ),
              const UpcomingRemindersSection(),
            ],
          ),
        ),
      ],
    );
  }
}
