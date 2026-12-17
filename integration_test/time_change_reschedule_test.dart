// Runs on macOS / iOS with the real system_time_events plugin:
//
//   flutter test integration_test/time_change_reschedule_test.dart -d macos
//
// (If `flutter test -d macos` reports "Failed to foreground app", use
// `flutter run -d macos integration_test/time_change_reschedule_test.dart`.)
//
// The native side posts the real NotificationCenter notifications
// (debug-only `debugPost`), so the observers, the event channel, the
// debounce and the time zone lookup are exercised without changing the
// system time zone (which needs admin rights).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:subtrack/reminders/device_time_zone.dart';
import 'package:subtrack/reminders/reminder_refresh_triggers.dart';
import 'package:subtrack/reminders/tz_local_zone.dart';
import 'package:system_time_events/system_time_events.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const events = SystemTimeEvents();

  testWidgets('native zone id resolves to timezone rules', (tester) async {
    final id = await events.currentTimeZone();
    expect(id, isNotNull);
    expect(id, contains('/'));
    final zone = DeviceTimeZone(readIdentifier: events.currentTimeZone);
    expect(await zone.refresh(), isTrue);
    expect(zone.current, isA<TzLocalZone>());
    expect(zone.current.name, id);
    await zone.dispose();
  });

  testWidgets('system notifications arrive as change events', (tester) async {
    final received = <SystemTimeChange>[];
    final sub = events.changes.listen(received.add);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await events.debugPost(SystemTimeChangeKind.timeZone);
      await events.debugPost(SystemTimeChangeKind.clock);
      await events.debugPost(SystemTimeChangeKind.dayChanged);
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await sub.cancel();
    expect(received.map((e) => e.kind), [
      SystemTimeChangeKind.timeZone,
      SystemTimeChangeKind.clock,
      SystemTimeChangeKind.dayChanged,
    ]);
    final id = await events.currentTimeZone();
    expect(received.map((e) => e.timeZone).toSet(), {id});
  });

  testWidgets('a burst of native events reschedules once', (tester) async {
    var zoneReads = 0;
    var reschedules = 0;
    final zone = DeviceTimeZone(
      readIdentifier: () {
        zoneReads++;
        return events.currentTimeZone();
      },
    );
    final resumed = StreamController<void>.broadcast();
    final triggers = ReminderRefreshTriggers(
      resumed: resumed.stream,
      timeChanges: events.changes,
      refreshTimeZone: zone.refresh,
      beforeReschedule: () async {},
      reschedule: () async => reschedules++,
    )..start();

    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await events.debugPost(SystemTimeChangeKind.timeZone);
      await events.debugPost(SystemTimeChangeKind.clock);
      resumed.add(null);
      await Future<void>.delayed(const Duration(seconds: 1));
      await triggers.idle;
    });

    expect(reschedules, 1);
    expect(zoneReads, 1);
    expect(zone.current, isA<TzLocalZone>());
    await triggers.dispose();
    await resumed.close();
    await zone.dispose();
  });
}
