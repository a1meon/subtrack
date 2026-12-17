import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/di.dart';
import '../../domain/entities/planned_reminder.dart';
import '../../domain/entities/reminder_settings.dart';

part 'reminder_controller.g.dart';

/// Device-level reminder settings (§8).
@riverpod
Stream<ReminderSettings> reminderSettings(Ref ref) =>
    ref.watch(reminderServiceProvider).watchSettings();

/// "接下来 14 天的提醒" (docs/design/04 §5 point 7).
@riverpod
Stream<List<PlannedReminder>> upcomingReminders(Ref ref) =>
    ref.watch(reminderServiceProvider).watchUpcoming(const Duration(days: 14));

/// [DeviceSettingsStore] key recording that notification permission has been
/// requested (or already granted) on this device (`{"asked": true}`), so
/// launch/resume sync can distinguish "never asked" from "denied/disabled".
const notificationPermissionAskedKey = 'notificationPermissionAsked';

/// Last known notification permission:
/// - `null`: never asked on this device yet (and no existing subscriptions).
/// - `false`: denied or disabled in OS settings (home and reminder banners).
/// - `true`: granted.
@Riverpod(keepAlive: true)
class NotificationPermission extends _$NotificationPermission {
  bool? _askedCache;
  int _epoch = 0;

  @override
  bool? build() => null;

  /// Requests OS notification permission explicitly (first subscription added
  /// or tapping 「去开启」 on the reminder settings banner, §8).
  Future<bool> ensure() async {
    final epoch = ++_epoch;
    final granted = await ref.read(reminderServiceProvider).ensurePermission();
    _askedCache = true;
    await _persistAsked();
    if (!ref.mounted || epoch != _epoch) return granted;
    state = granted;
    return granted;
  }

  /// Requests permission on the user's first saved subscription (manual add or
  /// web reader save). Becomes a no-op once already granted or already asked on
  /// this device.
  Future<bool> ensureIfNeeded() async {
    if (state == true) return true;
    if (await _wasAsked()) return state ?? false;
    return ensure();
  }

  /// Read-only sync of OS notification authorization status without prompting
  /// the user (`ReminderService.checkPermissions`). Called on app launch and
  /// whenever the app returns to the foreground (`AppLifecycleState.resumed`).
  Future<bool?> sync() async {
    final epoch = ++_epoch;
    final bool granted;
    try {
      granted = await ref.read(reminderServiceProvider).checkPermissions();
    } on Object {
      return state;
    }
    if (!ref.mounted || epoch != _epoch) return state;
    if (granted) {
      _askedCache = true;
      await _persistAsked();
      if (!ref.mounted || epoch != _epoch) return state;
      state = true;
      return true;
    }
    final asked = await _wasAsked();
    if (!ref.mounted || epoch != _epoch) return state;
    if (asked) {
      state = false;
      return false;
    }
    final hasSubscriptions = await _hasSubscriptions();
    if (!ref.mounted || epoch != _epoch) return state;
    if (hasSubscriptions) {
      state = false;
      return false;
    }
    state = null;
    return null;
  }

  Future<bool> _wasAsked() async {
    if (_askedCache == true) return true;
    try {
      final json = await ref
          .read(deviceSettingsStoreProvider)
          .watchJson(notificationPermissionAskedKey)
          .first;
      final asked = json?['asked'] == true;
      _askedCache = asked;
      return asked;
    } on Object {
      return _askedCache ?? false;
    }
  }

  Future<void> _persistAsked() async {
    try {
      await ref.read(deviceSettingsStoreProvider).putJson(
        notificationPermissionAskedKey,
        const {'asked': true},
      );
    } on Object {
      // Best-effort device-local persistence; keep in-memory cache.
    }
  }

  Future<bool> _hasSubscriptions() async {
    try {
      final home = await ref
          .read(subscriptionRepositoryProvider)
          .watchHome()
          .first;
      return home.isNotEmpty;
    } on Object {
      return false;
    }
  }
}
