import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// docs/architecture.md §7.2: the web view must not pose as a system browser,
/// so the native sources must leave the User-Agent alone.
void main() {
  test('native sources never override the User-Agent', () {
    final sources = Directory('darwin/session_webview/Sources')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.swift'))
        .toList();
    expect(sources, isNotEmpty);

    final override = RegExp(
      r'customUserAgent|applicationNameForUserAgent|user-agent',
      caseSensitive: false,
    );
    for (final file in sources) {
      expect(
        override.hasMatch(file.readAsStringSync()),
        isFalse,
        reason: '${file.path} overrides the User-Agent',
      );
    }
  });
}
