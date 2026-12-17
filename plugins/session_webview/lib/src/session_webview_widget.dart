import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Platform view type; must match `sessionWebViewViewType` on the native side.
const String sessionWebViewViewType = 'app.subtrack/session_webview';

/// Visible login web view bound to one account's isolated data store (§7).
///
/// Navigations to hosts outside [allowedHosts] are blocked natively (OAuth
/// hosts such as Google sign-in must be listed explicitly by the rule).
class SessionWebView extends StatelessWidget {
  const SessionWebView({
    super.key,
    required this.sessionKey,
    required this.initialUrl,
    required this.allowedHosts,
    this.onUrlChanged,
  });

  /// UUID of the WKWebsiteDataStore (`Account.sessionKey`, local only).
  final String sessionKey;
  final Uri initialUrl;
  final List<String> allowedHosts;

  /// Main-frame URL changes, used to evaluate `login.loggedInWhen`.
  // TODO(B5): wire up via SessionWebViewEventsApi keyed by platform view id.
  final ValueChanged<Uri>? onUrlChanged;

  @override
  Widget build(BuildContext context) {
    final params = <String, Object?>{
      'sessionKey': sessionKey,
      'initialUrl': initialUrl.toString(),
      'allowedHosts': allowedHosts,
    };
    // TODO(B5): the native view factory is not registered yet.
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: sessionWebViewViewType,
          creationParams: params,
          creationParamsCodec: const StandardMessageCodec(),
        );
      case TargetPlatform.macOS:
        return AppKitView(
          viewType: sessionWebViewViewType,
          creationParams: params,
          creationParamsCodec: const StandardMessageCodec(),
        );
      case TargetPlatform.android:
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
        return const Center(child: Text('SessionWebView is not supported yet'));
    }
  }
}
