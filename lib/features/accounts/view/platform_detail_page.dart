import 'package:material_ui/material_ui.dart';

import 'platform_detail_view.dart';

/// Phone route for platform detail (docs/design/04 §2); on Mac the same
/// view is shown in the detail pane instead.
class PlatformDetailPage extends StatelessWidget {
  const PlatformDetailPage({
    super.key,
    required this.platformId,
    this.highlightAccountId,
  });

  final String platformId;
  final String? highlightAccountId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: PlatformDetailView(
          platformId: platformId,
          highlightAccountId: highlightAccountId,
        ),
      ),
    );
  }
}
