import 'package:material_ui/material_ui.dart';

/// Reminder settings (docs/design/04 §5). Placeholder for F6.
class ReminderSettingsPage extends StatelessWidget {
  const ReminderSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('提醒设置')),
      body: const Center(child: Text('TODO(F6): 提醒时间点、每天几点、即将到来的提醒')),
    );
  }
}
