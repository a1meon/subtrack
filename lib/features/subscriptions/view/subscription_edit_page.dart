import 'package:material_ui/material_ui.dart';

import 'subscription_editor.dart';

/// Phone route hosting [SubscriptionEditor] full screen.
class SubscriptionEditPage extends StatelessWidget {
  const SubscriptionEditPage({
    super.key,
    this.subscriptionId,
    this.platformId,
    this.accountId,
  });

  /// null = new subscription.
  final String? subscriptionId;
  final String? platformId;
  final String? accountId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SubscriptionEditor(
          subscriptionId: subscriptionId,
          platformId: platformId,
          accountId: accountId,
        ),
      ),
    );
  }
}
