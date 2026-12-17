import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:session_webview/session_webview.dart';

import '../../domain/entities/login_spec.dart';

part 'login_web_view.g.dart';

/// Builds the web view of the login page for [spec]; reports main-frame
/// URL changes through [onUrlChanged].
typedef LoginWebViewBuilder = Widget Function(
  BuildContext context,
  LoginSpec spec,
  ValueChanged<Uri> onUrlChanged,
);

/// The account's isolated [SessionWebView] (§7). Overridden with
/// `fakeLoginWebView` while the reader is the in-memory fake (`main.dart`)
/// and in tests.
@Riverpod(keepAlive: true)
LoginWebViewBuilder loginWebViewBuilder(Ref ref) => sessionLoginWebView;

/// The real web view.
Widget sessionLoginWebView(
  BuildContext context,
  LoginSpec spec,
  ValueChanged<Uri> onUrlChanged,
) => SessionWebView(
  sessionKey: spec.sessionKey,
  initialUrl: spec.loginUrl,
  allowedHosts: spec.allowedHosts,
  onUrlChanged: onUrlChanged,
);
