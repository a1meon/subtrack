#!/bin/sh
# Compiles the Foundation/CFNetwork-only plugin sources with the tests and runs them.
set -e
here="$(cd "$(dirname "$0")" && pwd)"
src="$here/../system_proxy/Sources/system_proxy"
out="$(mktemp -d)/pure_tests"
swiftc -swift-version 5 -framework CFNetwork -o "$out" \
  "$src/SystemProxyCore.swift" \
  "$here/main.swift"
"$out"
