import 'package:flutter/foundation.dart';

import '../session_webview_platform_interface.dart';
import 'messages.g.dart';

/// [SessionWebViewPlatform] backed by the Pigeon host API (iOS/macOS).
class PigeonSessionWebView extends SessionWebViewPlatform {
  PigeonSessionWebView({@visibleForTesting SessionWebViewHostApi? api})
    : _hostApi = api ?? SessionWebViewHostApi();

  final SessionWebViewHostApi _hostApi;

  @override
  Future<String> runSteps(
    String sessionKey,
    String stepsJson,
    List<String> allowedHosts,
  ) => _hostApi.runSteps(sessionKey, stepsJson, allowedHosts);

  @override
  Future<void> clear(String sessionKey) => _hostApi.clear(sessionKey);

  @override
  Future<bool> fillCredential(
    int viewId,
    String expectedOrigin,
    String username,
    String password,
  ) => _hostApi.fillCredential(viewId, expectedOrigin, username, password);
}
