import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/backend_lifecycle.dart';
import 'package:subtrack/reminders/time_change_watcher.dart';

void main() {
  late List<String> calls;
  late void Function() timeChanged;
  late BackendLifecycle lifecycle;

  BackendLifecycle make() => BackendLifecycle(
    rollOverdue: () async => calls.add('roll'),
    purgeDeleted: () async => calls.add('purge'),
    startReminders: () async => calls.add('start'),
    rescheduleAll: () async => calls.add('reschedule'),
    watcher: (onChange) {
      timeChanged = onChange;
      return TimeChangeWatcher(onChange: onChange);
    },
  );

  setUp(() => calls = []);

  testWidgets('launch rolls, purges and starts reminders', (tester) async {
    lifecycle = make();
    await lifecycle.start();
    expect(calls, ['roll', 'purge', 'start']);
    lifecycle.dispose();
  });

  testWidgets('returning to the foreground reschedules', (tester) async {
    lifecycle = make();
    await lifecycle.start();
    calls.clear();
    final binding = tester.binding;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(calls, ['roll', 'reschedule']);
    lifecycle.dispose();
  });

  testWidgets('a time zone or clock change reschedules', (tester) async {
    lifecycle = make();
    await lifecycle.start();
    calls.clear();
    timeChanged();
    await tester.pump();
    expect(calls, ['roll', 'reschedule']);
    lifecycle.dispose();
  });

  testWidgets('failures are logged, not thrown', (tester) async {
    lifecycle = BackendLifecycle(
      rollOverdue: () async => throw StateError('db closed'),
      purgeDeleted: () async {},
      startReminders: () async {},
      rescheduleAll: () async => calls.add('reschedule'),
    );
    await lifecycle.start();
    await lifecycle.refresh();
    expect(calls, isEmpty);
    lifecycle.dispose();
  });
}
