/// Removes an account's on-device web session (cookies, storage) when the
/// account is deleted (§7). Implemented with `SessionWebViewClient.clear`.
abstract interface class SessionCleaner {
  Future<void> clear(String sessionKey);
}
