#!/bin/sh
# Compiles Foundation-only UpdaterPlatformCore.swift with pure Swift tests and runs them.
set -e
here="$(cd "$(dirname "$0")" && pwd)"
src="$here/../updater_platform/Sources/updater_platform"
out="$(mktemp -d)/pure_tests"
swiftc -swift-version 5 -o "$out" \
  "$src/UpdaterPlatformCore.swift" \
  "$here/main.swift"
"$out"
