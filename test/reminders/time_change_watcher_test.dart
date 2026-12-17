import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/reminders/time_change_watcher.dart';

/// A DateTime whose zone can be faked (DateTime's own is the host's).
class _ZonedTime implements DateTime {
  _ZonedTime(this._utc, this.timeZoneOffset, this.timeZoneName);

  final DateTime _utc;
  @override
  final Duration timeZoneOffset;
  @override
  final String timeZoneName;

  @override
  Duration difference(DateTime other) =>
      _utc.difference(other is _ZonedTime ? other._utc : other);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late DateTime utc;
  late Duration offset;
  late String zone;
  late Duration mono;
  late int fired;
  late TimeChangeWatcher watcher;

  setUp(() {
    utc = DateTime.utc(2026, 12, 17, 9);
    offset = const Duration(hours: -8);
    zone = 'PST';
    mono = Duration.zero;
    fired = 0;
    watcher = TimeChangeWatcher(
      onChange: () => fired++,
      now: () => _ZonedTime(utc, offset, zone),
      elapsed: () => mono,
    )..resetBaseline();
  });

  void advance(Duration d) {
    utc = utc.add(d);
    mono += d;
  }

  test('normal passage of time does not fire', () {
    for (var i = 0; i < 10; i++) {
      advance(const Duration(minutes: 1));
      expect(watcher.check(), isFalse);
    }
    expect(fired, 0);
  });

  test('time zone change fires once', () {
    advance(const Duration(minutes: 1));
    offset = const Duration(hours: 8);
    zone = 'CST';
    expect(watcher.check(), isTrue);
    advance(const Duration(minutes: 1));
    expect(watcher.check(), isFalse);
    expect(fired, 1);
  });

  test('zone name change with the same offset fires', () {
    zone = 'MST-other';
    expect(watcher.check(), isTrue);
  });

  test('a wall-clock jump fires; small drift does not', () {
    mono += const Duration(minutes: 1);
    utc = utc.add(const Duration(minutes: 1, seconds: 30));
    expect(watcher.check(), isFalse);
    mono += const Duration(minutes: 1);
    utc = utc.add(const Duration(hours: 3));
    expect(watcher.check(), isTrue);
    // Backwards too.
    mono += const Duration(minutes: 1);
    utc = utc.subtract(const Duration(hours: 1));
    expect(watcher.check(), isTrue);
    expect(fired, 2);
  });

  test('resetBaseline absorbs a change made meanwhile', () {
    offset = const Duration(hours: 9);
    watcher.resetBaseline();
    expect(watcher.check(), isFalse);
  });
}
