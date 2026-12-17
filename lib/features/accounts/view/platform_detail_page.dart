import 'package:material_ui/material_ui.dart';

/// Platform & multi-account detail (docs/design/04 §2). Placeholder for F3.
class PlatformDetailPage extends StatelessWidget {
  const PlatformDetailPage({super.key, required this.platformId});

  final String platformId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(platformId)),
      body: const Center(child: Text('TODO(F3): 平台详情与账号列表')),
    );
  }
}
