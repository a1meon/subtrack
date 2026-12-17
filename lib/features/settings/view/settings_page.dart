import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/appearance.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_segmented.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../home/view/sync_status_text.dart';

/// Settings (docs/design/04 §7). Reminders and appearance work; cloud
/// sync sign-in, currency and saved logins are task F6.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final mode = ref.watch(appearanceProvider);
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
                  title: '同步与账户',
                  footer: '登录后可在你的设备间同步订阅记录，平台登录信息不会同步。云同步登录即将推出。',
                  children: [FormRow(label: '状态', trailing: SyncStatusText())],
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
