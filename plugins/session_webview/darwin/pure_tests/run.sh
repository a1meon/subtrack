#!/bin/sh
# Compiles the plugin sources that need no Flutter with the tests and runs them.
set -e
here="$(cd "$(dirname "$0")" && pwd)"
src="$here/../session_webview/Sources/session_webview"
out="$(mktemp -d)/pure_tests"
swiftc -swift-version 5 -o "$out" \
  "$src/JSONPath.swift" "$src/HostAllowlist.swift" "$src/StepExtraction.swift" \
  "$src/LoginSecurityPolicy.swift" "$src/KeychainStore.swift" \
  "$src/SessionDataStores.swift" \
  "$here/main.swift"
"$out"
