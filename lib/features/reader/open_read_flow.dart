import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_tokens.dart';
import '../../shared/widgets/toast.dart';
import '../subscriptions/view/open_subscription_editor.dart';
import 'read_flow_result.dart';
import 'view/read_flow_page.dart';

/// Opens the read flow: pushed full screen on phones, a 900×700 panel
/// (at most 90% of the window) on wider windows (docs/design/04 §4 ②),
/// then follows up on how it ended (toast, or the form for「手动填写」 /
/// 「修改后保存」).
Future<ReadFlowResult?> openReadFlow(
  BuildContext context, {
  required String platformId,
  String? accountId,
  bool relogin = false,
}) async {
  final t = context.tokens;
  final size = MediaQuery.sizeOf(context);
  final ReadFlowResult? result;
  if (size.width < t.layout.breakpointMedium) {
    result = await context.push<ReadFlowResult>(
      Routes.read(platformId, accountId: accountId, relogin: relogin),
    );
  } else {
    result = await showDialog<ReadFlowResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: t.colors.bgCanvas,
        insetPadding: EdgeInsets.all(t.space.s6),
        // Avoid anti-aliased ClipRRect layers over native PlatformView
        // (AppKitView / UiKitView), which break macOS WebView hit-testing.
        clipBehavior: Clip.none,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: t.colors.borderDefault),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 900,
            maxHeight: (size.height * 0.9).clamp(0, 700),
          ),
          child: ReadFlowPage(
            platformId: platformId,
            accountId: accountId,
            relogin: relogin,
          ),
        ),
      ),
    );
  }
  if (result == null || !context.mounted) return result;
  switch (result.exit) {
    case ReadFlowExit.closed:
      break;
    case ReadFlowExit.saved:
      showToast(context, '已保存读取结果');
    case ReadFlowExit.keptAccount:
      showToast(context, '已保存账号');
    case ReadFlowExit.manual:
    case ReadFlowExit.editAfter:
      final subscriptionId = result.subscriptionId;
      await openSubscriptionEditor(
        context,
        subscriptionId: subscriptionId,
        platformId: subscriptionId == null ? platformId : null,
        accountId: subscriptionId == null ? result.accountId : null,
      );
  }
  return result;
}
