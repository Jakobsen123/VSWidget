#!/bin/sh
# Builds VSWidget and packages it as a drag-to-Applications disk image.
# Usage: scripts/make-dmg.sh [version]    (writes dist/VSWidget-<version>.dmg)
set -eu

cd "$(dirname "$0")/.."
VERSION="${1:-dev}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

xcodebuild \
  -project VSWidget.xcodeproj \
  -scheme VSWidget \
  -configuration Release \
  -derivedDataPath "$WORK/build" \
  MARKETING_VERSION="${VERSION#v}" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  -quiet

mkdir -p "$WORK/dmg" dist
ditto "$WORK/build/Build/Products/Release/VSWidget.app" "$WORK/dmg/VSWidget.app"
ln -s /Applications "$WORK/dmg/Applications"

DMG="dist/VSWidget-$VERSION.dmg"
rm -f "$DMG"
hdiutil create -volname VSWidget -srcfolder "$WORK/dmg" -fs HFS+ -format UDZO -ov "$DMG" >/dev/null
echo "$DMG"
