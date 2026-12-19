import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:session_webview/session_webview.dart';

import '../../app/di.dart';
import '../../domain/entities/login_spec.dart';
import 'view/fake_login_web_view.dart';

part 'login_web_view.g.dart';

/// Builds the web view of the login page for [spec]; reports main-frame
/// URL changes through [onUrlChanged] and optional W1 autofill/OAuth events.
typedef LoginWebViewBuilder = Widget Function(
  BuildContext context,
  LoginSpec spec,
  ValueChanged<Uri> onUrlChanged, {
  ValueChanged<int>? onViewCreated,
  ValueChanged<String>? onNavigationStatus,
  ValueChanged<String>? onBlockedThirdPartyAuth,
  void Function(String origin, bool hasPasswordField)? onLoginFormDetected,
  void Function(String origin, String username, String password)?
  onCredentialSubmitted,
});

/// The account's isolated [SessionWebView] (§7), or [fakeLoginWebView] in
/// fake-data mode (`--dart-define=SUBTRACK_FAKE_DATA=true` and widget tests).
@Riverpod(keepAlive: true)
LoginWebViewBuilder loginWebViewBuilder(Ref ref) =>
    ref.watch(useFakeDataProvider) ? fakeLoginWebView : sessionLoginWebView;

/// The real web view.
Widget sessionLoginWebView(
  BuildContext context,
  LoginSpec spec,
  ValueChanged<Uri> onUrlChanged, {
  ValueChanged<int>? onViewCreated,
  ValueChanged<String>? onNavigationStatus,
  ValueChanged<String>? onBlockedThirdPartyAuth,
  void Function(String origin, bool hasPasswordField)? onLoginFormDetected,
  void Function(String origin, String username, String password)?
  onCredentialSubmitted,
}) => SessionWebView(
  sessionKey: spec.sessionKey,
  initialUrl: spec.loginUrl,
  allowedHosts: spec.allowedHosts,
  onUrlChanged: onUrlChanged,
  onViewCreated: onViewCreated,
  onNavigationStatus: onNavigationStatus,
  onBlockedThirdPartyAuth: onBlockedThirdPartyAuth,
  onLoginFormDetected: onLoginFormDetected,
  onCredentialSubmitted: onCredentialSubmitted,
);
