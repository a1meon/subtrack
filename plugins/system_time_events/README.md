# system_time_events

SubTrack 内部插件（iOS 17+ / macOS 14+，darwin 共享 Swift 实现）：把系统时区和系统时间变化通知转给 Dart，并返回当前 IANA 时区，用于提醒重排（架构 §8）。

| 事件 | 来源 |
| --- | --- |
| `timeZone` | `NSSystemTimeZoneDidChange` |
| `clock` | `NSSystemClockDidChange` |
| `significant` | iOS `UIApplication.significantTimeChangeNotification` |
| `dayChanged` | `NSCalendarDayChanged` |
| `wake` | macOS `NSWorkspace.didWakeNotification` |

```dart
const events = SystemTimeEvents();
events.changes.listen((c) => print('${c.kind} ${c.timeZone}'));
final zone = await events.currentTimeZone(); // 'Asia/Shanghai'
```

没有原生端时（单测、其他平台）`changes` 为空流，`currentTimeZone()` 返回 null。
