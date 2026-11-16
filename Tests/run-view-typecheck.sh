#!/usr/bin/env bash
#
# Typechecks every Swift file in the app against minimal SwiftUI / Network
# shims, so view-layer compile errors surface on Linux instead of only in the
# macOS CI run. The shims mirror the real framework signatures closely enough
# to catch things like binding a closure to Slider's value-taking
# `minimumValueLabel:` parameter.
#
# Usage:
#   ./Tests/run-view-typecheck.sh
#   SWIFTC=/path/to/swiftc ./Tests/run-view-typecheck.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

SWIFTC="${SWIFTC:-swiftc}"
if ! command -v "$SWIFTC" >/dev/null 2>&1; then
  echo "error: swiftc not found. Set SWIFTC=/path/to/swiftc." >&2
  exit 1
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/modules" "$WORK/src"

"$SWIFTC" -emit-module -module-name SwiftUI \
  -emit-module-path "$WORK/modules/SwiftUI.swiftmodule" \
  -parse-as-library Tests/ViewTypecheck/SwiftUI.swift

"$SWIFTC" -emit-module -module-name Network \
  -emit-module-path "$WORK/modules/Network.swiftmodule" \
  -parse-as-library Tests/ViewTypecheck/Network.swift

# Copy the sources without their #Preview blocks: previews need the real
# Preview macro, which the shim cannot provide.
python3 - "$WORK/src" <<'PY'
import pathlib, sys

out = pathlib.Path(sys.argv[1])
for path in sorted(pathlib.Path("brokenithm-swiftui").rglob("*.swift")):
    source = path.read_text()
    marker = source.find("#Preview")
    if marker != -1:
        source = source[:marker].rstrip() + "\n"
    (out / path.name).write_text(source)
PY

cd "$WORK/src"
"$SWIFTC" -typecheck -swift-version 5 \
  -I "$WORK/modules" \
  ./*.swift

echo "ALL VIEWS TYPECHECK"
