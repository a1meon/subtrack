import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/env.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/features/reader/view/browser_login_actions.dart';

import '../helpers/pump_app.dart';

/// Google accounts cannot sign in inside the app; the bill copied from the
/// browser replaces the automatic read.
void main() {
  testWidgets('opens the fixed billing page and returns to paste', (t) async {
    const channel = MethodChannel('app.subtrack/deep_link');
    final messenger = t.binding.defaultBinaryMessenger;
    final opened = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      opened.add(call.arguments);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    const gpt = Platform(
      id: 'chatgpt',
      name: 'ChatGPT',
      monogram: 'G',
      colorLight: '#ffffff',
      colorDark: '#000000',
      supportsWebReader: true,
    );
    expect(BrowserLoginActions.canPasteBill(gpt), isTrue);
    expect(
      BrowserLoginActions.canPasteBill(gpt.copyWith(id: 'cursor')),
      isFalse,
    );
    var pasted = 0;
    await pumpWidgetInApp(
      t,
      child: Scaffold(
        body: BrowserLoginActions(
          platform: gpt,
          viaBill: true,
          onManual: () => pasted++,
        ),
      ),
    );
    await t.tap(find.text('在浏览器打开账单'));
    await t.pumpAndSettle();
    expect(opened, ['https://chatgpt.com/#settings/Billing']);
    await t.tap(find.text('粘贴账单'));
    expect(pasted, 1);
    expect(find.text('手动填写'), findsNothing);
  }, skip: !AppEnv.standalone);
}
