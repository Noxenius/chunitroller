#!/usr/bin/env bash
#
# Type-checks and runs the touch engine against a tiny SwiftUI shim, so the
# input logic can be verified on Linux without Xcode.
#
# Usage:
#   SWIFTC=/path/to/swiftc ./Tests/run-engine-tests.sh
#
# Any Swift 6 toolchain works (https://swift.org/download). The app itself is
# still built with Xcode; this only exercises InputSettings + TouchInputEngine.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SWIFTC="${SWIFTC:-swiftc}"
OUT="${OUT:-$ROOT/build/engine-tests}"

mkdir -p "$OUT"
cd "$OUT"

"$SWIFTC" -emit-module -module-name SwiftUI -emit-module-path SwiftUI.swiftmodule \
  "$ROOT/Tests/EngineTests/SwiftUI.swift"
"$SWIFTC" -emit-library -static -module-name SwiftUI -I . -o libSwiftUI.a \
  "$ROOT/Tests/EngineTests/SwiftUI.swift"

"$SWIFTC" -O -I . -L . -lSwiftUI -Xlinker --allow-shlib-undefined -o engine-test \
  "$ROOT/brokenithm-swiftui/Input/InputSettings.swift" \
  "$ROOT/brokenithm-swiftui/Input/TouchInputEngine.swift" \
  "$ROOT/Tests/EngineTests/main.swift"

./engine-test
