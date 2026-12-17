import 'package:session_webview/session_webview.dart';

import 'session_cleaner.dart';

/// [SessionCleaner] backed by the native session_webview plugin (§7).
class SessionWebViewCleaner implements SessionCleaner {
  const SessionWebViewCleaner([this._client = const SessionWebViewClient()]);

  final SessionWebViewClient _client;

  @override
  Future<void> clear(String sessionKey) => _client.clear(sessionKey);
}
