// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Device-level reminder settings (§8).

@ProviderFor(reminderSettings)
final reminderSettingsProvider = ReminderSettingsProvider._();

/// Device-level reminder settings (§8).

final class ReminderSettingsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ReminderSettings>,
          ReminderSettings,
          Stream<ReminderSettings>
        >
    with $FutureModifier<ReminderSettings>, $StreamProvider<ReminderSettings> {
  /// Device-level reminder settings (§8).
  ReminderSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderSettingsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSettingsHash();

  @$internal
  @override
  $StreamProviderElement<ReminderSettings> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<ReminderSettings> create(Ref ref) {
    return reminderSettings(ref);
  }
}

String _$reminderSettingsHash() => r'49867dc6642d05708560380f1c406f37244f787a';

/// "接下来 14 天的提醒" (docs/design/04 §5 point 7).

@ProviderFor(upcomingReminders)
final upcomingRemindersProvider = UpcomingRemindersProvider._();

/// "接下来 14 天的提醒" (docs/design/04 §5 point 7).

final class UpcomingRemindersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlannedReminder>>,
          List<PlannedReminder>,
          Stream<List<PlannedReminder>>
        >
    with
        $FutureModifier<List<PlannedReminder>>,
        $StreamProvider<List<PlannedReminder>> {
  /// "接下来 14 天的提醒" (docs/design/04 §5 point 7).
  UpcomingRemindersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingRemindersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingRemindersHash();

  @$internal
  @override
  $StreamProviderElement<List<PlannedReminder>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PlannedReminder>> create(Ref ref) {
    return upcomingReminders(ref);
  }
}

String _$upcomingRemindersHash() => r'cd03c06e4550973abf892f737bc1deef1c696a0e';

/// Last known notification permission:
/// - `null`: never asked on this device yet (and no existing subscriptions).
/// - `false`: denied or disabled in OS settings (home and reminder banners).
/// - `true`: granted.

@ProviderFor(NotificationPermission)
final notificationPermissionProvider = NotificationPermissionProvider._();

/// Last known notification permission:
/// - `null`: never asked on this device yet (and no existing subscriptions).
/// - `false`: denied or disabled in OS settings (home and reminder banners).
/// - `true`: granted.
final class NotificationPermissionProvider
    extends $NotifierProvider<NotificationPermission, bool?> {
  /// Last known notification permission:
  /// - `null`: never asked on this device yet (and no existing subscriptions).
  /// - `false`: denied or disabled in OS settings (home and reminder banners).
  /// - `true`: granted.
  NotificationPermissionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationPermissionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationPermissionHash();

  @$internal
  @override
  NotificationPermission create() => NotificationPermission();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool?>(value),
    );
  }
}

String _$notificationPermissionHash() =>
    r'a773ead452c65c805d810cf01862d161c97f0191';

/// Last known notification permission:
/// - `null`: never asked on this device yet (and no existing subscriptions).
/// - `false`: denied or disabled in OS settings (home and reminder banners).
/// - `true`: granted.

abstract class _$NotificationPermission extends $Notifier<bool?> {
  bool? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool?, bool?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool?, bool?>,
              bool?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
