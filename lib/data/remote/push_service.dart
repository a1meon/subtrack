/// Push notifications (FCM). Reserved only; not used in phase one
/// (docs/architecture.md §9, §16.5).
abstract interface class PushService {
  /// TODO(phase 2): register the FCM token in `public.devices`.
  Future<void> registerDevice();
}
