import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/backend_lifecycle.dart';
import 'package:subtrack/reminders/time_change_watcher.dart';

void main() {
  late List<String> calls;
  late void Function() timeChanged;
  late StreamController<Object?> native;
  late BackendLifecycle lifecycle;

  const debounce = Duration(milliseconds: 300);

  BackendLifecycle make() => BackendLifecycle(
    rollOverdue: () async => calls.add('roll'),
    purgeDeleted: () async => calls.add('purge'),
    startReminders: () async => calls.add('start'),
    rescheduleAll: () async => calls.add('reschedule'),
    refreshTimeZone: () async => calls.add('zone'),
    systemTimeChanges: native.stream,
    watcher: (onChange) {
      timeChanged = onChange;
      return TimeChangeWatcher(onChange: onChange);
    },
  );

  setUp(() {
    calls = [];
    native = StreamController<Object?>.broadcast();
  });

  Future<void> resume(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
  }

  testWidgets('launch reads the zone, rolls, purges and starts reminders', (
    tester,
  ) async {
    lifecycle = make();
    await lifecycle.start();
    expect(calls, ['zone', 'roll', 'purge', 'start']);
    lifecycle.dispose();
  });

  testWidgets('returning to the foreground reschedules after the debounce', (
    tester,
  ) async {
    lifecycle = make();
    await lifecycle.start();
    calls.clear();
    await resume(tester);
    await tester.pump(debounce - const Duration(milliseconds: 1));
    expect(calls, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls, ['zone', 'roll', 'reschedule']);
    lifecycle.dispose();
  });

  testWidgets('a native time zone or clock event reschedules', (tester) async {
    lifecycle = make();
    await lifecycle.start();
    calls.clear();
    native.add('timeZone');
    await tester.pump(debounce);
    expect(calls, ['zone', 'roll', 'reschedule']);
    lifecycle.dispose();
  });

  testWidgets('the polling fallback reschedules', (tester) async {
    lifecycle = make();
    await lifecycle.start();
    calls.clear();
    timeChanged();
    await tester.pump(debounce);
    expect(calls, ['zone', 'roll', 'reschedule']);
    lifecycle.dispose();
  });

  testWidgets('native events, poll and resume together reschedule once', (
    tester,
  ) async {
    lifecycle = make();
    await lifecycle.start();
    calls.clear();
    native
      ..add('timeZone')
      ..add('clock')
      ..add('significant');
    await tester.pump(const Duration(milliseconds: 100));
    timeChanged();
    await resume(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(calls, ['zone', 'roll', 'reschedule']);
    lifecycle.dispose();
  });

  testWidgets('refresh() runs immediately', (tester) async {
    lifecycle = make();
    await lifecycle.start();
    calls.clear();
    await lifecycle.refresh();
    expect(calls, ['zone', 'roll', 'reschedule']);
    lifecycle.dispose();
  });

  testWidgets('nothing runs after dispose', (tester) async {
    lifecycle = make();
    await lifecycle.start();
    calls.clear();
    native.add('timeZone');
    lifecycle.dispose();
    await tester.pump(const Duration(seconds: 1));
    native.add('clock');
    await tester.pump(const Duration(seconds: 1));
    expect(calls, isEmpty);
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
    lifecycle.onResumed();
    await tester.pump(debounce);
    expect(calls, isEmpty);
    lifecycle.dispose();
  });

  testWidgets('a failed reminder scheduler does not prevent sync startup', (
    tester,
  ) async {
    lifecycle = BackendLifecycle(
      rollOverdue: () async {},
      purgeDeleted: () async {},
      startReminders: () async => throw StateError('notifications unavailable'),
      rescheduleAll: () async {},
      startSync: () async => calls.add('sync'),
    );
    addTearDown(lifecycle.dispose);
    await lifecycle.start();
    expect(calls, ['sync']);
  });

  testWidgets('time zone and cleanup failures do not block starting sync', (
    tester,
  ) async {
    lifecycle = BackendLifecycle(
      refreshTimeZone: () async => throw StateError('zone unavailable'),
      rollOverdue: () async => calls.add('roll'),
      purgeDeleted: () async => throw StateError('purge failed'),
      startReminders: () async => calls.add('reminders'),
      rescheduleAll: () async {},
      startSync: () async => calls.add('sync'),
    );
    addTearDown(lifecycle.dispose);
    await lifecycle.start();
    expect(calls, ['roll', 'reminders', 'sync']);
  });

  testWidgets('launch starts sync and foreground resume notifies sync', (
    tester,
  ) async {
    lifecycle = BackendLifecycle(
      rollOverdue: () async => calls.add('roll'),
      purgeDeleted: () async => calls.add('purge'),
      startReminders: () async => calls.add('startReminders'),
      rescheduleAll: () async => calls.add('reschedule'),
      refreshTimeZone: () async => calls.add('zone'),
      startSync: () async => calls.add('startSync'),
      onSyncResume: () async => calls.add('syncResume'),
    );
    await lifecycle.start();
    expect(calls, ['zone', 'roll', 'purge', 'startReminders', 'startSync']);
    calls.clear();

    await resume(tester);
    await tester.pump(debounce);
    expect(calls, contains('syncResume'));
    lifecycle.dispose();
  });

  testWidgets(
    'checkRuleUpdates runs non-blocking on launch & resume without re-entrancy',
    (tester) async {
      var ruleChecks = 0;
      var gate = Completer<void>();
      lifecycle = BackendLifecycle(
        rollOverdue: () async => calls.add('roll'),
        purgeDeleted: () async => calls.add('purge'),
        startReminders: () async => calls.add('startReminders'),
        rescheduleAll: () async => calls.add('reschedule'),
        checkRuleUpdates: () {
          ruleChecks++;
          return gate.future;
        },
      );

      // start() must complete immediately without waiting for rule update I/O.
      await lifecycle.start();
      expect(calls, ['roll', 'purge', 'startReminders']);
      expect(ruleChecks, 1);

      // Resuming while the first check is still in flight must NOT re-enter.
      lifecycle.onResumed();
      await tester.pump();
      await tester.pump();
      expect(ruleChecks, 1);

      // After the first check completes, the next resume triggers a new check.
      gate.complete();
      await tester.pump();
      gate = Completer<void>();
      lifecycle.onResumed();
      await tester.pump();
      await tester.pump();
      expect(ruleChecks, 2);

      gate.complete();
      await tester.pump();
      lifecycle.dispose();
    },
  );

  testWidgets('offline error in checkRuleUpdates does not crash lifecycle', (
    tester,
  ) async {
    var attempts = 0;
    lifecycle = BackendLifecycle(
      rollOverdue: () async {},
      purgeDeleted: () async {},
      startReminders: () async {},
      rescheduleAll: () async {},
      checkRuleUpdates: () async {
        attempts++;
        throw StateError('offline token=secret123');
      },
    );

    await lifecycle.start();
    await tester.pump();
    expect(attempts, 1);

    lifecycle.onResumed();
    await tester.pump();
    await tester.pump();
    expect(attempts, 2);
    lifecycle.dispose();
  });

  testWidgets(
    'checkAppUpdate runs non-blocking on launch & resume without re-entrancy',
    (tester) async {
      var appChecks = 0;
      var gate = Completer<void>();
      lifecycle = BackendLifecycle(
        rollOverdue: () async => calls.add('roll'),
        purgeDeleted: () async => calls.add('purge'),
        startReminders: () async => calls.add('startReminders'),
        rescheduleAll: () async => calls.add('reschedule'),
        checkAppUpdate: () {
          appChecks++;
          return gate.future;
        },
      );

      await lifecycle.start();
      expect(calls, ['roll', 'purge', 'startReminders']);
      expect(appChecks, 1);

      lifecycle.onResumed();
      await tester.pump();
      await tester.pump();
      expect(appChecks, 1);

      gate.complete();
      await tester.pump();
      gate = Completer<void>();
      lifecycle.onResumed();
      await tester.pump();
      await tester.pump();
      expect(appChecks, 2);

      gate.complete();
      await tester.pump();
      lifecycle.dispose();
    },
  );

  testWidgets('offline error in checkAppUpdate does not crash lifecycle', (
    tester,
  ) async {
    var attempts = 0;
    lifecycle = BackendLifecycle(
      rollOverdue: () async {},
      purgeDeleted: () async {},
      startReminders: () async {},
      rescheduleAll: () async {},
      checkAppUpdate: () async {
        attempts++;
        throw StateError('offline token=secret456');
      },
    );

    await lifecycle.start();
    await tester.pump();
    expect(attempts, 1);

    lifecycle.onResumed();
    await tester.pump();
    await tester.pump();
    expect(attempts, 2);
    lifecycle.dispose();
  });
}
