import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/login_spec.dart';
import '../../../shared/widgets/app_button.dart';

/// [LoginWebViewBuilder] used with the in-memory reader: a stand-in sign-in
/// page, so the login flow can be used and screenshotted without networking.
Widget fakeLoginWebView(
  BuildContext context,
  LoginSpec spec,
  ValueChanged<Uri> onUrlChanged, {
  ValueChanged<int>? onViewCreated,
  ValueChanged<String>? onNavigationStatus,
  ValueChanged<String>? onBlockedThirdPartyAuth,
  void Function(String origin, bool hasPasswordField)? onLoginFormDetected,
  void Function(String origin, String username, String password)?
  onCredentialSubmitted,
}) => FakeLoginWebView(
  spec: spec,
  onUrlChanged: onUrlChanged,
  onBlockedThirdPartyAuth: onBlockedThirdPartyAuth,
);

/// See [fakeLoginWebView].
class FakeLoginWebView extends StatelessWidget {
  const FakeLoginWebView({
    super.key,
    required this.spec,
    required this.onUrlChanged,
    this.onBlockedThirdPartyAuth,
  });

  final LoginSpec spec;
  final ValueChanged<Uri> onUrlChanged;
  final ValueChanged<String>? onBlockedThirdPartyAuth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final host = spec.loginUrl.host;
    InputDecoration field(String hint) => InputDecoration(
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: c.bgSubtle,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c.borderStrong),
      ),
    );
    return ColoredBox(
      color: c.bgCanvas,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(t.space.s6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '登录 $host',
                  textAlign: TextAlign.center,
                  style: t.text.title2,
                ),
                SizedBox(height: t.space.s1),
                Text(
                  '演示登录页（假实现，不联网）',
                  textAlign: TextAlign.center,
                  style: t.text.footnote.copyWith(color: c.textTertiary),
                ),
                SizedBox(height: t.space.s5),
                TextField(decoration: field('邮箱')),
                SizedBox(height: t.space.s3),
                TextField(obscureText: true, decoration: field('密码')),
                SizedBox(height: t.space.s4),
                AppButton.primary(
                  label: '登录',
                  expand: true,
                  onPressed: () => onUrlChanged(Uri.https(host, '/home')),
                ),
                SizedBox(height: t.space.s3),
                AppButton(
                  label: '使用 Google 账号登录',
                  expand: true,
                  onPressed: () =>
                      onUrlChanged(Uri.https('accounts.google.com', '/signin')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
