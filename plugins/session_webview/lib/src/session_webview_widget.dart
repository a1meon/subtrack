import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'messages.g.dart';
import 'session_webview_events.dart';

/// Platform view type; must match `sessionWebViewViewType` on the native side.
const String sessionWebViewViewType = 'app.subtrack/session_webview';

/// Visible login web view bound to one account's isolated data store (§7).
///
/// Main-frame navigations to hosts outside [allowedHosts] are blocked
/// natively. Navigations or pop-ups targeting restricted third-party OAuth
/// hosts (Google, Apple, Microsoft, Live, GitHub) are blocked natively and
/// reported through [onBlockedThirdPartyAuth].
class SessionWebView extends StatefulWidget {
  const SessionWebView({
    super.key,
    required this.sessionKey,
    required this.initialUrl,
    required this.allowedHosts,
    this.onUrlChanged,
    this.onNavigationStatus,
    this.onViewCreated,
    this.onBlockedThirdPartyAuth,
    this.onLoginFormDetected,
    this.onCredentialSubmitted,
  });

  /// UUID of the WKWebsiteDataStore (`Account.sessionKey`, local only).
  final String sessionKey;
  final Uri initialUrl;
  final List<String> allowedHosts;

  /// Main-frame HTTPS origin only. This does not establish login.
  final ValueChanged<Uri>? onUrlChanged;
  final ValueChanged<String>? onNavigationStatus;

  /// Invoked once the underlying native platform view is created, providing
  /// the `viewId` needed for [SessionWebViewClient.fillCredential].
  final ValueChanged<int>? onViewCreated;

  /// Invoked when a main-frame navigation or pop-up targeting a restricted
  /// third-party OAuth provider is blocked natively.
  final ValueChanged<String>? onBlockedThirdPartyAuth;

  /// Invoked when the main frame detects or updates a visible login form.
  /// `origin` is constructed natively from `WKFrameInfo.securityOrigin`.
  final void Function(String origin, bool hasPasswordField)?
  onLoginFormDetected;

  /// Invoked when the main frame submits a non-empty credential draft.
  /// `origin` is constructed natively from `WKFrameInfo.securityOrigin`.
  final void Function(String origin, String username, String password)?
  onCredentialSubmitted;

  @override
  State<SessionWebView> createState() => _SessionWebViewState();
}

class _SessionWebViewState extends State<SessionWebView> {
  int? _viewId;

  /// Eagerly claims pointer/drag/scroll gestures so outer dialogs or sheets
  /// never swallow taps inside the native WKWebView.
  static const Set<Factory<OneSequenceGestureRecognizer>> _gestureRecognizers =
      {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)};

  void _registerListeners(int id) {
    SessionWebViewEvents.instance.register(
      id,
      SessionWebViewEventHandlers(
        onNavigationStatus: (status) => widget.onNavigationStatus?.call(status),
        onUrlChanged: (uri) => widget.onUrlChanged?.call(uri),
        onBlockedThirdPartyAuth: (host) =>
            widget.onBlockedThirdPartyAuth?.call(host),
        onLoginFormDetected: (origin, hasPasswordField) =>
            widget.onLoginFormDetected?.call(origin, hasPasswordField),
        onCredentialSubmitted: (origin, username, password) =>
            widget.onCredentialSubmitted?.call(origin, username, password),
      ),
    );
  }

  void _onCreated(int id) {
    if (!mounted) return;
    _viewId = id;
    _registerListeners(id);
    widget.onViewCreated?.call(id);
    unawaited(_start(id));
  }

  Future<void> _start(int id) async {
    try {
      await SessionWebViewHostApi().startLogin(id);
    } on Object {
      if (mounted && _viewId == id) widget.onNavigationStatus?.call('failed');
    }
  }

  @override
  void didUpdateWidget(covariant SessionWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final id = _viewId;
    if (id != null && widget.sessionKey == oldWidget.sessionKey) {
      _registerListeners(id);
    }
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
          gestureRecognizers: _gestureRecognizers,
          onPlatformViewCreated: _onCreated,
        );
      case TargetPlatform.macOS:
        return AppKitView(
          key: key,
          viewType: sessionWebViewViewType,
          creationParams: params,
          creationParamsCodec: const StandardMessageCodec(),
          gestureRecognizers: _gestureRecognizers,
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
