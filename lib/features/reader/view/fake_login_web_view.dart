import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/login_spec.dart';
import '../../../shared/widgets/app_button.dart';

/// [LoginWebViewBuilder] used with the in-memory reader: a stand-in sign-in
/// page, so the login flow can be used and screenshotted before the real
/// web view and reader rules (B5/B6) are wired in.
Widget fakeLoginWebView(
  BuildContext context,
  LoginSpec spec,
  ValueChanged<Uri> onUrlChanged,
) => FakeLoginWebView(spec: spec, onUrlChanged: onUrlChanged);

/// See [fakeLoginWebView].
class FakeLoginWebView extends StatelessWidget {
  const FakeLoginWebView({
    super.key,
    required this.spec,
    required this.onUrlChanged,
  });

  final LoginSpec spec;
  final ValueChanged<Uri> onUrlChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final host = spec.loginUrl.host;
    InputDecoration field(String hint) => InputDecoration(
      hintText: hint,
      isDense: true,
      border: const OutlineInputBorder(),
    );
    return ColoredBox(
      color: t.colors.bgSurface,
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
                  style: t.text.footnote.copyWith(color: t.colors.textTertiary),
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
