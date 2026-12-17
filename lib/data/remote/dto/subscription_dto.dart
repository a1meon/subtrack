/// Whitelist DTO for `public.subscriptions` (docs/architecture.md §5).
///
/// TODO(B3): explicit `toRemoteJson()` / `fromRemoteJson()` with hard-coded
/// fields, plus a unit test asserting local-only fields never appear.
/// `localUpdatedAt` is never sent; `updated_at` from the server maps to
/// `serverUpdatedAt`. `price_minor`/`currency` may both be null. Rows with
/// a null `userId` are backfilled with the signed-in user before upload.
class SubscriptionDto {}
