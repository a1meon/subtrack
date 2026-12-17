/// Whitelist DTO for `public.accounts` (docs/architecture.md §5).
///
/// TODO(B3): must never serialise `sessionKey`, `lastReadAt`, `readStatus`
/// or `localUpdatedAt`; server `updated_at` maps to `serverUpdatedAt`.
class AccountDto {}
