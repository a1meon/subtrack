# updater_platform

Darwin (iOS 17+ / macOS 14+) platform plugin for SubTrack's multi-source updater (`docs/architecture.md` §11.2):

- **macOS**: mounts verified `.dmg` files strictly inside the app-controlled `subtrack-updates/` cache/temp directory via `NSWorkspace.shared.open`, terminates the app cleanly via `NSApp.terminate(nil)`, and opens allowlisted release pages.
- **iOS**: enforces read-only sandbox rules (refuses binary installation) and opens only `https://testflight.apple.com` and `https://apps.apple.com` links via `UIApplication.shared.open`.
