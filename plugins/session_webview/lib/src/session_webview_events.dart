import 'package:flutter/foundation.dart';

import 'messages.g.dart';

/// Callback bundle registered per visible [SessionWebView] platform view id.
class SessionWebViewEventHandlers {
  const SessionWebViewEventHandlers({
    this.onUrlChanged,
    this.onNavigationStatus,
    this.onBlockedThirdPartyAuth,
    this.onLoginFormDetected,
    this.onCredentialSubmitted,
  });

  final ValueChanged<Uri>? onUrlChanged;
  final ValueChanged<String>? onNavigationStatus;
  final ValueChanged<String>? onBlockedThirdPartyAuth;
  final void Function(String origin, bool hasPasswordField)?
  onLoginFormDetected;
  final void Function(String origin, String username, String password)?
  onCredentialSubmitted;
}

/// Routes `SessionWebViewEventsApi` calls from native to the
/// [SessionWebView] widget that owns the platform view id.
class SessionWebViewEvents implements SessionWebViewEventsApi {
  SessionWebViewEvents._();

  static final SessionWebViewEvents instance = SessionWebViewEvents._();

  final Map<int, SessionWebViewEventHandlers> _listeners = {};
  bool _registered = false;

  void register(int viewId, SessionWebViewEventHandlers handlers) {
    if (!_registered) {
      SessionWebViewEventsApi.setUp(this);
      _registered = true;
    }
    _listeners[viewId] = handlers;
  }

  void unregister(int viewId) => _listeners.remove(viewId);

  @override
  void onNavigationStatus(int viewId, String status) =>
      _listeners[viewId]?.onNavigationStatus?.call(status);

  @override
  void onUrlChanged(int viewId, String url) {
    final uri = Uri.tryParse(url);
    if (uri != null) _listeners[viewId]?.onUrlChanged?.call(uri);
  }

  @override
  void onBlockedThirdPartyAuth(int viewId, String providerHost) {
    _listeners[viewId]?.onBlockedThirdPartyAuth?.call(providerHost);
  }

  @override
  void onLoginFormDetected(int viewId, String origin, bool hasPasswordField) {
    _listeners[viewId]?.onLoginFormDetected?.call(origin, hasPasswordField);
  }

  @override
  void onCredentialSubmitted(
    int viewId,
    String origin,
    String username,
    String password,
  ) {
    _listeners[viewId]?.onCredentialSubmitted?.call(origin, username, password);
  }
}
