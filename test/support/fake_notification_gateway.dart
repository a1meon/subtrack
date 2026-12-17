import 'package:subtrack/reminders/notification_gateway.dart';

/// Records what the scheduler hands to the OS.
class FakeGateway implements NotificationGateway {
  final scheduled =
      <
        int,
        ({
          DateTime fireAt,
          String title,
          String payload,
          NotificationCategory category,
        })
      >{};
  var cancelAllCalls = 0;
  void Function(NotificationEvent)? onEvent;
  bool permission = true;

  @override
  Future<void> initialize(void Function(NotificationEvent) onEvent) async =>
      this.onEvent = onEvent;

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Future<int> pendingCount() async => scheduled.length;

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime fireAt,
    required String title,
    required String body,
    required NotificationCategory category,
    required String payload,
  }) async => scheduled[id] = (
    fireAt: fireAt,
    title: title,
    payload: payload,
    category: category,
  );
}
