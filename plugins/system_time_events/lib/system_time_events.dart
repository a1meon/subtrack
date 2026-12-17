/// System time zone / clock change events (iOS 17+ / macOS 14+).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Why the system time changed.
enum SystemTimeChangeKind {
  /// The system time zone changed (`NSSystemTimeZoneDidChange`).
  timeZone,

  /// The clock was set (`NSSystemClockDidChange`).
  clock,

  /// iOS significant time change (midnight, carrier time, DST).
  significant,

  /// The calendar day changed (`NSCalendarDayChanged`).
  dayChanged,

  /// macOS woke from sleep; the clock may have jumped.
  wake,

  /// Unrecognised native event.
  unknown,
}

/// One change event with the time zone that is current afterwards.
typedef SystemTimeChange = ({SystemTimeChangeKind kind, String? timeZone});

/// Native time change notifications and the current IANA time zone.
///
/// On platforms without the native side (tests, Android/Windows for now)
/// [changes] is empty and [currentTimeZone] returns null.
class SystemTimeEvents {
  const SystemTimeEvents();

  static const _methods = MethodChannel('subtrack/system_time_events');
  static const _events = EventChannel('subtrack/system_time_events/changes');

  /// Change events while listened to (broadcast by the engine per listener).
  Stream<SystemTimeChange> get changes => _events
      .receiveBroadcastStream()
      .map(_decode)
      .handleError((Object _) {}, test: (e) => e is MissingPluginException);

  /// The system IANA time zone (e.g. `Asia/Shanghai`), null if unavailable.
  Future<String?> currentTimeZone() async {
    try {
      return await _methods.invokeMethod<String>('currentTimeZone');
    } on MissingPluginException {
      return null;
    }
  }

  /// Debug builds only: makes the native side post the real system
  /// notification for [kind] (iOS: not `wake`; macOS: not `significant`),
  /// so the whole path can be exercised without changing system time.
  @visibleForTesting
  Future<void> debugPost(SystemTimeChangeKind kind) =>
      _methods.invokeMethod<void>('debugPost', kind.name);

  static SystemTimeChange _decode(Object? event) {
    final map = event is Map ? event : const <Object?, Object?>{};
    final kind = map['kind'];
    final zone = map['timeZone'];
    return (
      kind: SystemTimeChangeKind.values.firstWhere(
        (k) => k.name == kind,
        orElse: () => SystemTimeChangeKind.unknown,
      ),
      timeZone: zone is String ? zone : null,
    );
  }
}
