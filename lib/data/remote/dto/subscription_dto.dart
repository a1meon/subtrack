/// Whitelist DTO for `public.subscriptions` (docs/architecture.md §5).
///
/// TODO(B3): explicit `toRemoteJson()` / `fromRemoteJson()` with hard-coded
/// fields, plus a unit test asserting local-only fields never appear.
class SubscriptionDto {}
