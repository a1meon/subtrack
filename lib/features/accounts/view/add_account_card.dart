import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/platform.dart';
import '../../../shared/quota_format.dart';
import '../../reader/open_read_flow.dart';
import '../../subscriptions/view/method_choice.dart';
import '../../subscriptions/view/open_subscription_editor.dart';
import 'direct_secret_sheet.dart';

/// Launches the add-account flow for [platform]: offers direct-secret /
/// web-read or manual entry depending on platform capabilities.
Future<void> triggerAddAccount(BuildContext context, Platform platform) async {
  final hasAuto = platform.supportsWebReader || supportsDirectSecret(platform);
  if (hasAuto) {
    final method = await showMethodChoiceSheet(context, platform);
    if (method == null || !context.mounted) return;
    if (method == AddMethod.read) {
      await openReadFlow(context, platformId: platform.id);
      return;
    }
    if (method == AddMethod.directSecret) {
      await openDirectSecretDialog(context, platform: platform);
      return;
    }
  }
  await openSubscriptionEditor(
    context,
    platformId: platform.id,
    newAccount: true,
  );
}
