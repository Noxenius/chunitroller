#!/usr/bin/env bash
#
# Builds an unsigned .ipa that can be sideloaded with Sideloadly, AltStore,
# TrollStore, etc. Requires macOS with Xcode 16 or newer.
#
# Usage:
#   ./scripts/build-unsigned-ipa.sh [version]
#
# The IPA lands next to the script as Brokenithm-SwiftUI-<version>-unsigned.ipa
#
set -euo pipefail

SCHEME="brokenithm-swiftui"
PROJECT="brokenithm-swiftui.xcodeproj"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "error: xcodebuild not found. This script needs macOS with Xcode installed." >&2
  echo "       On Linux/Windows, run the 'Release IPA' GitHub Actions workflow instead." >&2
  exit 1
fi

VERSION="${1:-$(sed -nE 's/^[[:space:]]*MARKETING_VERSION = ([^;]+);/\1/p' "$PROJECT/project.pbxproj" | head -1)}"
BUILD_NUMBER="$(date -u +%Y%m%d%H%M)"
DERIVED="build/DerivedData"
APP="$DERIVED/Build/Products/Release-iphoneos/$SCHEME.app"
IPA="Brokenithm-SwiftUI-$VERSION-unsigned.ipa"

echo "Building $SCHEME $VERSION ($BUILD_NUMBER)"

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED" \
  MARKETING_VERSION="$VERSION" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGN_ENTITLEMENTS="" \
  build

test -d "$APP" || { echo "error: $APP was not produced" >&2; exit 1; }

rm -rf build/Payload
mkdir -p build/Payload
cp -R "$APP" build/Payload/
rm -f "$IPA"
(cd build && zip -qry "../$IPA" Payload)

shasum -a 256 "$IPA" | tee "$IPA.sha256"
echo
echo "Done: $ROOT/$IPA"
