import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/domain/entities/reminder_settings.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('defaults: 3 and 1 days on, due day off; toggles persist', (
    tester,
  ) async {
    final c = await pumpApp(tester, location: '/settings/reminders');
    expect(find.text('提前 3 天'), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('每台设备都会各自提醒。提醒设置只对这台设备生效。'), findsOneWidget);
    expect(find.text('接下来 14 天没有提醒'), findsOneWidget);
    final switches = find.byType(Switch);
    expect(tester.widget<Switch>(switches.at(0)).value, isTrue);
    expect(tester.widget<Switch>(switches.at(2)).value, isFalse);
    await tester.tap(switches.at(2));
    await tester.pumpAndSettle();
    final s = await c.read(reminderServiceProvider).watchSettings().first;
    expect(s, const ReminderSettings(offsets: [3, 1, 0]));
  });

  testWidgets('test notification gives feedback', (tester) async {
    await pumpApp(tester, location: '/settings/reminders');
    await tester.tap(find.text('发送一条测试通知'));
    await tester.pump();
    expect(find.text('5 秒后会收到一条测试通知'), findsOneWidget);
  });
}
