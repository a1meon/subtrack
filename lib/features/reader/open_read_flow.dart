import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import '../../shared/widgets/toast.dart';
import '../subscriptions/view/open_subscription_editor.dart';
import 'read_flow_result.dart';
import 'view/read_flow_page.dart';

/// Opens the read flow: pushed full screen on phones (on the root navigator so
/// it stacks cleanly above bottom-drawer modals and returns right back to them
/// on `‹ 返回`), or a 900×700 panel on wider windows, then follows up on how it
/// ended (toast, or the form for「手动填写」 / 「修改后保存」).
///
/// Pass [handleManualExit] = `false` when called from inside
/// [SubscriptionEditor] so the editor itself can transition straight to the
/// form or stay on method choice when the user taps `‹ 返回`.
Future<ReadFlowResult?> openReadFlow(
  BuildContext context, {
  required String platformId,
  String? accountId,
  bool relogin = false,
  bool handleManualExit = true,
}) async {
  final t = context.tokens;
  final c = t.colors;
  final size = MediaQuery.sizeOf(context);
  final ReadFlowResult? result;
  if (size.width < t.layout.breakpointMedium) {
    result = await Navigator.of(context, rootNavigator: true)
        .push<ReadFlowResult>(
          MaterialPageRoute<ReadFlowResult>(
            builder: (_) => ReadFlowPage(
              platformId: platformId,
              accountId: accountId,
              relogin: relogin,
            ),
          ),
        );
  } else {
    final modalHeight = (size.height * 0.88).clamp(0.0, 640.0);
    result = await showDialog<ReadFlowResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        // The themed ShapeBorder paints a full-size foreground layer.
        // Flutter's macOS compositor then routes clicks to FlutterView
        // instead of WKWebView. Paint the border behind the page below.
        shape: const RoundedRectangleBorder(),
        insetPadding: EdgeInsets.all(t.space.s6),
        // Avoid anti-aliased ClipRRect layers over native PlatformView
        // (AppKitView / UiKitView), which break macOS WebView hit-testing.
        clipBehavior: Clip.none,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 520, maxHeight: modalHeight),
          child: Container(
            width: 520,
            decoration: BoxDecoration(
              color: c.bgCanvas,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.borderDefault, width: 1),
              boxShadow: t.elevation.overlay,
            ),
            child: ReadFlowPage(
              platformId: platformId,
              accountId: accountId,
              relogin: relogin,
            ),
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
      if (!handleManualExit) break;
      final subscriptionId = result.subscriptionId;
      await openSubscriptionEditor(
        context,
        subscriptionId: subscriptionId,
        platformId: subscriptionId == null ? platformId : null,
        accountId: subscriptionId == null ? result.accountId : null,
        newAccount: result.accountId == null,
        suggestedLabel: result.suggestedLabel,
      );
  }
  return result;
}
