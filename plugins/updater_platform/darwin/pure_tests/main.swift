import Foundation

private var failures = 0

private func check(_ condition: Bool, _ message: String) {
  if !condition {
    fputs("FAIL: \(message)\n", stderr)
    failures += 1
  }
}

private func runInstallerPathTests() {
  let fm = FileManager.default
  let sandbox = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
    .appendingPathComponent("updater-platform-test-\(UUID().uuidString)", isDirectory: true)
  let allowedRoot = sandbox.appendingPathComponent("subtrack-updates", isDirectory: true)
  let siblingEvil = sandbox.appendingPathComponent("subtrack-updates-evil", isDirectory: true)
  let outsideDir = sandbox.appendingPathComponent("outside", isDirectory: true)

  defer { try? fm.removeItem(at: sandbox) }

  try! fm.createDirectory(at: allowedRoot, withIntermediateDirectories: true)
  try! fm.createDirectory(at: siblingEvil, withIntermediateDirectories: true)
  try! fm.createDirectory(at: outsideDir, withIntermediateDirectories: true)

  let validDmg = allowedRoot.appendingPathComponent("SubTrack-1.0.0.dmg")
  try! Data("dmg-bytes".utf8).write(to: validDmg)

  let scriptFile = allowedRoot.appendingPathComponent("evil.sh")
  try! Data("#!/bin/sh\n".utf8).write(to: scriptFile)

  let appDir = allowedRoot.appendingPathComponent("Fake.app", isDirectory: true)
  try! fm.createDirectory(at: appDir, withIntermediateDirectories: true)

  let dmgDir = allowedRoot.appendingPathComponent("NotAFile.dmg", isDirectory: true)
  try! fm.createDirectory(at: dmgDir, withIntermediateDirectories: true)

  let outsideDmg = outsideDir.appendingPathComponent("outside.dmg")
  try! Data("dmg-bytes".utf8).write(to: outsideDmg)

  let siblingDmg = siblingEvil.appendingPathComponent("sibling.dmg")
  try! Data("dmg-bytes".utf8).write(to: siblingDmg)

  let symlinkEscape = allowedRoot.appendingPathComponent("escape.dmg")
  try! fm.createSymbolicLink(at: symlinkEscape, withDestinationURL: outsideDmg)

  let symlinkInternal = allowedRoot.appendingPathComponent("internal-link.dmg")
  try! fm.createSymbolicLink(at: symlinkInternal, withDestinationURL: validDmg)

  let roots = [allowedRoot]

  // Valid regular .dmg inside controlled cache directory succeeds.
  check(
    UpdaterPlatformCore.validateInstallerPath(validDmg.path, allowedRoots: roots) != nil,
    "valid .dmg inside allowedRoot must pass"
  )

  // Non-.dmg extensions are rejected.
  check(
    UpdaterPlatformCore.validateInstallerPath(scriptFile.path, allowedRoots: roots) == nil,
    ".sh file must be rejected"
  )
  check(
    UpdaterPlatformCore.validateInstallerPath(appDir.path, allowedRoots: roots) == nil,
    ".app directory must be rejected"
  )
  check(
    UpdaterPlatformCore.validateInstallerPath(dmgDir.path, allowedRoots: roots) == nil,
    "directory ending in .dmg must be rejected"
  )

  // Outside paths, sibling prefix escapes, traversal, and symlinks are rejected.
  check(
    UpdaterPlatformCore.validateInstallerPath(outsideDmg.path, allowedRoots: roots) == nil,
    "outside .dmg must be rejected"
  )
  check(
    UpdaterPlatformCore.validateInstallerPath(siblingDmg.path, allowedRoots: roots) == nil,
    "sibling prefix subtrack-updates-evil must be rejected"
  )
  check(
    UpdaterPlatformCore.validateInstallerPath(
      allowedRoot.path + "/../outside/outside.dmg",
      allowedRoots: roots
    ) == nil,
    "parent traversal .. must be rejected"
  )
  check(
    UpdaterPlatformCore.validateInstallerPath(symlinkEscape.path, allowedRoots: roots) == nil,
    "symlink escaping allowedRoot must be rejected"
  )
  check(
    UpdaterPlatformCore.validateInstallerPath(symlinkInternal.path, allowedRoots: roots) == nil,
    "even internal symlink must be rejected"
  )
  check(
    UpdaterPlatformCore.validateInstallerPath("", allowedRoots: roots) == nil,
    "empty path must be rejected"
  )
}

private func runExternalURLTests() {
  // iOS allows ONLY testflight.apple.com and apps.apple.com over HTTPS.
  check(
    UpdaterPlatformCore.validateExternalUpdateURL(
      "https://testflight.apple.com/join/ABC123",
      isMacOS: false
    ) != nil,
    "iOS must allow https://testflight.apple.com"
  )
  check(
    UpdaterPlatformCore.validateExternalUpdateURL(
      "https://apps.apple.com/app/id123456789",
      isMacOS: false
    ) != nil,
    "iOS must allow https://apps.apple.com"
  )
  check(
    UpdaterPlatformCore.validateExternalUpdateURL(
      "http://testflight.apple.com/join/ABC123",
      isMacOS: false
    ) == nil,
    "iOS must reject http:// downgrade"
  )
  check(
    UpdaterPlatformCore.validateExternalUpdateURL(
      "https://github.com/a1meon/subtrack-releases/releases/latest",
      isMacOS: false
    ) == nil,
    "iOS must reject github.com release links"
  )
  check(
    UpdaterPlatformCore.validateExternalUpdateURL(
      "https://testflight.apple.com@evil.example/join/ABC",
      isMacOS: false
    ) == nil,
    "userinfo host spoofing must be rejected"
  )

  // macOS allows Apple hosts + official three-source /a1meon/subtrack-releases/ paths (a1meon_admin on Gitee).
  for url in [
    "https://testflight.apple.com/join/ABC123",
    "https://apps.apple.com/app/id123456789",
    "https://cnb.cool/a1meon/subtrack-releases/-/releases",
    "https://gitee.com/a1meon_admin/subtrack-releases/releases/tag/v1.0.0",
    "https://github.com/a1meon/subtrack-releases/releases/latest",
  ] {
    check(
      UpdaterPlatformCore.validateExternalUpdateURL(url, isMacOS: true) != nil,
      "macOS must allow \(url)"
    )
  }

  for badUrl in [
    "https://github.com/other/repo/releases/latest",
    "https://gitee.com/a1meon/subtrack-releases/releases",
    "https://github.com/a1meon_admin/subtrack-releases/releases",
    "https://cnb.cool/a1meon_admin/subtrack-releases/-/releases",
    "https://github.com/a1meon/subtrack-releases/../subtrack",
    "https://github.com/a1meon/subtrack-releases/%2e%2e/other",
    "https://evil.example/a1meon/subtrack-releases/releases",
    "http://github.com/a1meon/subtrack-releases/releases/latest",
    "file:///Applications/SubTrack.app",
  ] {
    check(
      UpdaterPlatformCore.validateExternalUpdateURL(badUrl, isMacOS: true) == nil,
      "macOS must reject \(badUrl)"
    )
  }
}

runInstallerPathTests()
runExternalURLTests()

if failures > 0 {
  fputs("\(failures) test(s) failed.\n", stderr)
  exit(1)
}
print("updater_platform pure Swift tests passed.")
