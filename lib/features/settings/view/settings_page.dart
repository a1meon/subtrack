import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';

/// Settings: cloud sync, reminders, appearance, about. Placeholder for F6.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('提醒'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.reminderSettings),
          ),
          const ListTile(title: Text('TODO(F6): 云同步、外观、关于')),
        ],
      ),
    );
  }
}
