/// Result of the most recent read for an account; local only, never synced.
enum ReadStatus { never, ok, needsLogin, ruleError, unsupported }
