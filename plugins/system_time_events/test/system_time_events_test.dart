import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:system_time_events/system_time_events.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const methods = MethodChannel('subtrack/system_time_events');
  const events = 'subtrack/system_time_events/changes';

  tearDown(() {
    messenger.setMockMethodCallHandler(methods, null);
    messenger.setMockStreamHandler(const EventChannel(events), null);
  });

  test('currentTimeZone returns the native identifier', () async {
    messenger.setMockMethodCallHandler(
      methods,
      (call) async => call.method == 'currentTimeZone' ? 'Asia/Tokyo' : null,
    );
    expect(await const SystemTimeEvents().currentTimeZone(), 'Asia/Tokyo');
  });

  test('currentTimeZone is null without the native side', () async {
    expect(await const SystemTimeEvents().currentTimeZone(), isNull);
  });

  test('changes decode kind and time zone', () async {
    messenger.setMockStreamHandler(
      const EventChannel(events),
      MockStreamHandler.inline(
        onListen: (_, sink) {
          sink
            ..success({'kind': 'timeZone', 'timeZone': 'Europe/Paris'})
            ..success({'kind': 'clock', 'timeZone': 'Europe/Paris'})
            ..success({'kind': 'mystery'})
            ..endOfStream();
        },
      ),
    );
    expect(await const SystemTimeEvents().changes.toList(), [
      (kind: SystemTimeChangeKind.timeZone, timeZone: 'Europe/Paris'),
      (kind: SystemTimeChangeKind.clock, timeZone: 'Europe/Paris'),
      (kind: SystemTimeChangeKind.unknown, timeZone: null),
    ]);
  });
}
