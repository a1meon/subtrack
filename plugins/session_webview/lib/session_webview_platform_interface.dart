import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'src/pigeon_session_webview.dart';

/// Platform interface for session_webview (docs/architecture.md §7).
///
/// Android (androidx.webkit Profile) and Windows (WebView2 userDataFolder)
/// implementations will plug in here later without changing the public API.
abstract class SessionWebViewPlatform extends PlatformInterface {
  SessionWebViewPlatform() : super(token: _token);

  static final Object _token = Object();

  static SessionWebViewPlatform _instance = PigeonSessionWebView();

  /// The instance of [SessionWebViewPlatform] to use.
  static SessionWebViewPlatform get instance => _instance;

  static set instance(SessionWebViewPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// See [SessionWebViewClient.runSteps].
  Future<String> runSteps(
    String sessionKey,
    String stepsJson,
    List<String> allowedHosts,
  ) {
    throw UnimplementedError('runSteps() has not been implemented.');
  }

  /// See [SessionWebViewClient.clear].
  Future<void> clear(String sessionKey) {
    throw UnimplementedError('clear() has not been implemented.');
  }

  /// See [SessionWebViewClient.fillCredential].
  Future<bool> fillCredential(
    int viewId,
    String expectedOrigin,
    String username,
    String password,
  ) {
    throw UnimplementedError('fillCredential() has not been implemented.');
  }
}
