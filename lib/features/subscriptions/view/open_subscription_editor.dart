import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../reader/open_read_flow.dart';
import 'subscription_editor.dart';

/// Opens the add/edit form: a full-screen route on phones, a centred
/// 560-wide panel (max 80% of the window height) on wider windows
/// (docs/design/02 §8, 01 §8).
/// Popped by the form when the user picks「登录并自动读取」 in step 2.
class ReadFlowRequest {
  const ReadFlowRequest(this.platformId);
  final String platformId;
}

Future<void> openSubscriptionEditor(
  BuildContext context, {
  String? subscriptionId,
  String? platformId,
  String? accountId,
  bool newAccount = false,
}) async {
  final t = context.tokens;
  final size = MediaQuery.sizeOf(context);
  final Object? result;
  if (size.width < t.layout.breakpointMedium) {
    result = await context.push<Object?>(
      subscriptionId != null
          ? Routes.editSubscription(subscriptionId)
          : Routes.newSubscription(
              platformId: platformId,
              accountId: newAccount ? null : accountId,
            ),
    );
  } else {
    result = await showDialog<Object?>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: t.colors.bgCanvas,
        insetPadding: EdgeInsets.all(t.space.s6),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: t.layout.sheetDesktop,
            maxHeight: size.height * 0.8,
          ),
          child: SubscriptionEditor(
            subscriptionId: subscriptionId,
            platformId: platformId,
            accountId: accountId,
            newAccount: newAccount,
          ),
        ),
      ),
    );
  }
  // 「登录并自动读取」 in step 2 closed the form: continue with the read flow.
  if (result is ReadFlowRequest && context.mounted) {
    await openReadFlow(context, platformId: result.platformId);
  }
}
