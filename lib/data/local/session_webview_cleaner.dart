import 'package:flutter/services.dart';
import 'package:session_webview/session_webview.dart';

import 'session_cleaner.dart';

/// [SessionCleaner] backed by the native session_webview plugin (§7).
///
/// Retries transient `sessionInUse` failures with a short bounded backoff so a
/// newly popped `WKWebView` (route exit animation + async native `deinit`) or
/// finishing `StepRunner` can release its data store lock before giving up.
class SessionWebViewCleaner implements SessionCleaner {
  const SessionWebViewCleaner([
    this._client = const SessionWebViewClient(),
    this._retryDelays = defaultRetryDelays,
  ]);

  static const List<Duration> defaultRetryDelays = [
    Duration(milliseconds: 150),
    Duration(milliseconds: 250),
    Duration(milliseconds: 400),
    Duration(milliseconds: 600),
    Duration(milliseconds: 1000),
  ];

  final SessionWebViewClient _client;
  final List<Duration> _retryDelays;

  @override
  Future<void> clear(String sessionKey) async {
    var attempt = 0;
    while (true) {
      try {
        await _client.clear(sessionKey);
        return;
      } on PlatformException catch (e) {
        if (e.code != 'sessionInUse' || attempt >= _retryDelays.length) {
          rethrow;
        }
        await Future<void>.delayed(_retryDelays[attempt]);
        attempt++;
      }
    }
  }
}
