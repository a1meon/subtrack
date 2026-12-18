import Foundation

/// Pure-Foundation security validators and controlled update cache directory
/// resolution for `updater_platform` (docs/architecture.md §11.2).
///
/// Kept free of Flutter/AppKit/UIKit imports so it can be compiled and tested
/// directly with `swiftc` via `darwin/pure_tests/run.sh`.
public enum UpdaterPlatformCore {
  public static let updateSubdirectoryName = "subtrack-updates"

  public static let appleStoreHosts: Set<String> = [
    "testflight.apple.com",
    "apps.apple.com",
  ]

  /// Official release mirrors and their allowed path prefix. The Gitee
  /// namespace differs from CNB and GitHub.
  public static let officialReleasePathPrefixes: [String: String] = [
    "cnb.cool": "/a1meon/subtrack-releases/",
    "gitee.com": "/a1meon_admin/subtrack-releases/",
    "github.com": "/a1meon/subtrack-releases/",
  ]

  /// Returns the app-controlled temporary update directory
  /// (`<NSTemporaryDirectory()>/subtrack-updates`), creating it if needed.
  public static func primaryUpdateCacheDirectory(
    fileManager: FileManager = .default
  ) -> URL? {
    let tempDir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
      .appendingPathComponent(updateSubdirectoryName, isDirectory: true)
    do {
      try fileManager.createDirectory(
        at: tempDir,
        withIntermediateDirectories: true,
        attributes: [.posixPermissions: 0o700]
      )
      return tempDir.standardizedFileURL.resolvingSymlinksInPath()
    } catch {
      return nil
    }
  }

  /// Returns the canonical list of app-controlled update directories accepted
  /// by [validateInstallerPath]:
  /// - `<NSTemporaryDirectory()>/subtrack-updates`
  /// - `<Caches>/subtrack-updates` (and `<Caches>/<bundleId>/subtrack-updates`)
  public static func defaultAllowedInstallerRoots(
    fileManager: FileManager = .default,
    bundleIdentifier: String? = Bundle.main.bundleIdentifier
  ) -> [URL] {
    var roots: [URL] = []

    let tempRoot = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
      .appendingPathComponent(updateSubdirectoryName, isDirectory: true)
    roots.append(tempRoot)

    if let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first {
      roots.append(
        caches.appendingPathComponent(updateSubdirectoryName, isDirectory: true)
      )
      if let bid = bundleIdentifier, !bid.isEmpty {
        roots.append(
          caches
            .appendingPathComponent(bid, isDirectory: true)
            .appendingPathComponent(updateSubdirectoryName, isDirectory: true)
        )
      }
    }

    return roots
  }

  /// Validates that [rawPath] points to a real, non-symlink `.dmg` regular file
  /// located strictly inside one of [allowedRoots].
  ///
  /// Rejects:
  /// - empty strings, control characters, NUL bytes, or `..` segments;
  /// - symbolic links (either at the leaf or escaping the controlled directory);
  /// - directories or non-`.dmg` files (`.app`, `.sh`, `.pkg`, `.command`, etc.);
  /// - sibling prefix escapes (e.g., `subtrack-updates-evil/foo.dmg`).
  public static func validateInstallerPath(
    _ rawPath: String,
    allowedRoots: [URL],
    fileManager: FileManager = .default
  ) -> URL? {
    guard !rawPath.isEmpty else { return nil }
    guard !rawPath.unicodeScalars.contains(where: { $0.value < 0x20 || $0.value == 0x7F }) else {
      return nil
    }

    // Reject explicit parent-directory traversal segments before canonicalization.
    let rawSegments = rawPath.split(separator: "/", omittingEmptySubsequences: false)
    if rawSegments.contains(where: { $0 == ".." }) {
      return nil
    }

    let rawURL = URL(fileURLWithPath: rawPath)

    // Ensure the path exists and inspect without following a leaf symlink.
    guard let attrs = try? fileManager.attributesOfItem(atPath: rawURL.path) else {
      return nil
    }
    guard let fileType = attrs[.type] as? FileAttributeType,
          fileType == .typeRegular
    else {
      return nil
    }

    let canonicalFile = rawURL.standardizedFileURL.resolvingSymlinksInPath()

    // Strictly allow only `.dmg` disk images.
    guard canonicalFile.pathExtension.lowercased() == "dmg" else {
      return nil
    }

    // Verify again after resolving any intermediate symlinks that it is still a regular file.
    guard let resolvedAttrs = try? fileManager.attributesOfItem(atPath: canonicalFile.path),
          let resolvedType = resolvedAttrs[.type] as? FileAttributeType,
          resolvedType == .typeRegular
    else {
      return nil
    }

    let canonicalFilePath = canonicalFile.path
    for root in allowedRoots {
      let canonicalRoot = root.standardizedFileURL.resolvingSymlinksInPath()
      var rootPrefix = canonicalRoot.path
      if !rootPrefix.hasSuffix("/") {
        rootPrefix += "/"
      }
      if canonicalFilePath.hasPrefix(rootPrefix),
         canonicalFilePath.count > rootPrefix.count
      {
        return canonicalFile
      }
    }

    return nil
  }

  /// Validates an external update URL against the strict platform allowlist
  /// (docs/architecture.md §11.2):
  /// - Scheme MUST be `https` with no embedded userinfo (`user:pass@host`).
  /// - iOS: ONLY `testflight.apple.com` and `apps.apple.com`.
  /// - macOS: `testflight.apple.com`, `apps.apple.com`, or official three-source
  ///   release pages on `cnb.cool` / `gitee.com` / `github.com` whose path starts
  ///   with `/a1meon/subtrack-releases/` (`/a1meon_admin/subtrack-releases/` on
  ///   Gitee) without traversal segments.
  public static func validateExternalUpdateURL(
    _ rawURL: String,
    isMacOS: Bool
  ) -> URL? {
    let trimmed = rawURL.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, trimmed == rawURL else { return nil }
    guard !trimmed.unicodeScalars.contains(where: { $0.value <= 0x20 || $0.value == 0x7F }) else {
      return nil
    }

    guard let components = URLComponents(string: trimmed) else {
      return nil
    }
    guard components.scheme?.lowercased() == "https" else {
      return nil
    }
    guard components.user == nil, components.password == nil else {
      return nil
    }
    guard let rawHost = components.host, !rawHost.isEmpty else {
      return nil
    }
    let host = rawHost.lowercased()

    if appleStoreHosts.contains(host) {
      return components.url
    }

    if isMacOS, let officialPathPrefix = officialReleasePathPrefixes[host] {
      let encodedPath = components.percentEncodedPath.lowercased()
      if encodedPath.contains("%2e") || encodedPath.contains("%2f") || encodedPath.contains("%5c") {
        return nil
      }
      let path = components.path
      guard path.hasPrefix(officialPathPrefix) else {
        return nil
      }
      let segments = path.split(separator: "/")
      if segments.contains(where: { $0 == ".." || $0 == "." }) {
        return nil
      }
      return components.url
    }

    return nil
  }
}
