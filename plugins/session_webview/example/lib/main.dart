import 'package:material_ui/material_ui.dart';
import 'package:session_webview/session_webview.dart';

void main() {
  runApp(const ExampleApp());
}

/// Manual test bed for the native side (task B5).
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('session_webview example')),
        body: SessionWebView(
          sessionKey: '00000000-0000-0000-0000-000000000001',
          initialUrl: Uri.parse('https://example.com'),
          allowedHosts: const ['example.com'],
        ),
      ),
    );
  }
}
