import 'package:flutter/foundation.dart';

import 'messages.g.dart';

/// Routes `SessionWebViewEventsApi` calls from native to the
/// [SessionWebView] widget that owns the platform view id.
class SessionWebViewEvents implements SessionWebViewEventsApi {
  SessionWebViewEvents._();

  static final SessionWebViewEvents instance = SessionWebViewEvents._();

  final Map<int, ValueChanged<Uri>> _listeners = {};
  bool _registered = false;

  void register(int viewId, ValueChanged<Uri> onUrlChanged) {
    if (!_registered) {
      SessionWebViewEventsApi.setUp(this);
      _registered = true;
    }
    _listeners[viewId] = onUrlChanged;
  }

  void unregister(int viewId) => _listeners.remove(viewId);

  @override
  void onUrlChanged(int viewId, String url) {
    final uri = Uri.tryParse(url);
    if (uri != null) _listeners[viewId]?.call(uri);
  }
}
