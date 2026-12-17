import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'session_webview_events.dart';

/// Platform view type; must match `sessionWebViewViewType` on the native side.
const String sessionWebViewViewType = 'app.subtrack/session_webview';

/// Visible login web view bound to one account's isolated data store (§7).
///
/// Main-frame navigations to hosts outside [allowedHosts] are blocked
/// natively (OAuth hosts such as Google sign-in must be listed explicitly
/// by the rule). Entries are exact hosts or `*.example.com` for subdomains;
/// only `https` is allowed.
class SessionWebView extends StatefulWidget {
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
  final ValueChanged<Uri>? onUrlChanged;

  @override
  State<SessionWebView> createState() => _SessionWebViewState();
}

class _SessionWebViewState extends State<SessionWebView> {
  int? _viewId;

  void _onCreated(int id) {
    _viewId = id;
    SessionWebViewEvents.instance.register(id, (uri) {
      widget.onUrlChanged?.call(uri);
    });
  }

  @override
  void dispose() {
    final id = _viewId;
    if (id != null) SessionWebViewEvents.instance.unregister(id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final params = <String, Object?>{
      'sessionKey': widget.sessionKey,
      'initialUrl': widget.initialUrl.toString(),
      'allowedHosts': widget.allowedHosts,
    };
    // Changing sessionKey must create a new native view.
    final key = ValueKey(widget.sessionKey);
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return UiKitView(
          key: key,
          viewType: sessionWebViewViewType,
          creationParams: params,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _onCreated,
        );
      case TargetPlatform.macOS:
        return AppKitView(
          key: key,
          viewType: sessionWebViewViewType,
          creationParams: params,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _onCreated,
        );
      case TargetPlatform.android:
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
        return const Center(child: Text('SessionWebView is not supported yet'));
    }
  }
}
