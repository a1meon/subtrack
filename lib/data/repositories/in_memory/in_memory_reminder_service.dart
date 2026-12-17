import 'dart:async';

import '../../../domain/entities/planned_reminder.dart';
import '../../../domain/entities/reminder_settings.dart';
import '../reminder_service.dart';

/// Fake [ReminderService]: keeps settings in memory, schedules nothing.
class InMemoryReminderService implements ReminderService {
  InMemoryReminderService({bool permissionGranted = true})
    : _permissionGranted = permissionGranted;

  bool _permissionGranted;
  ReminderSettings _settings = const ReminderSettings();
  final StreamController<ReminderSettings> _changes =
      StreamController<ReminderSettings>.broadcast();

  /// Updates the simulated notification permission state (for tests).
  set permissionGranted(bool value) => _permissionGranted = value;

  @override
  Future<bool> checkPermissions() async => _permissionGranted;

  @override
  Future<bool> ensurePermission() async => _permissionGranted;

  @override
  Future<void> rescheduleAll() async {}

  @override
  Future<void> sendTestNotification() async {}

  @override
  Stream<List<PlannedReminder>> watchUpcoming(Duration window) =>
      Stream.value(const []);

  @override
  Stream<ReminderSettings> watchSettings() async* {
    yield _settings;
    yield* _changes.stream;
  }

  @override
  Future<void> updateSettings(ReminderSettings s) async {
    _settings = s;
    _changes.add(s);
  }

  @override
  Future<void> debugFireIn(Duration d) async {}
}
