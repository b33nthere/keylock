#!/usr/bin/env bash
# Regenerates docs/demo.gif from KeyLock's real views (no screen recording).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
swiftc -O -swift-version 5 -D DEMO -file-prefix-map "$PWD=." \
  App/KeyboardLocker.swift App/Overlay.swift App/MenuView.swift tools/demo/main.swift \
  -o build/make-demo
build/make-demo docs/demo.gif "$@"
