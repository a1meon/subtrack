import 'package:material_ui/material_ui.dart';

/// Read flow: login WebView, result confirmation, errors
/// (docs/design/04 §4). Placeholder for F5; not routed yet.
class ReadFlowPage extends StatelessWidget {
  const ReadFlowPage({super.key, required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('读取订阅')),
      body: const Center(child: Text('TODO(F5): 登录与读取流程')),
    );
  }
}
