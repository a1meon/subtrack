import 'package:material_ui/material_ui.dart';

/// Add / edit subscription (docs/design/04 §3). Placeholder for F4.
class SubscriptionEditPage extends StatelessWidget {
  const SubscriptionEditPage({super.key, this.subscriptionId});

  /// null = new subscription.
  final String? subscriptionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(subscriptionId == null ? '添加订阅' : '编辑订阅')),
      body: const Center(child: Text('TODO(F4): 订阅表单')),
    );
  }
}
