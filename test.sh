#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
app=.build/Vista.app
codesign --verify --deep --strict "$app"
for arch in arm64 x86_64; do lipo "$app/Contents/MacOS/Vista" -archs | grep -qw "$arch"; done
swiftc -D TESTING -swift-version 5 -target "$(uname -m)-apple-macos26.0" Sources/*.swift Tests/Check.swift -o .build/check
.build/check
