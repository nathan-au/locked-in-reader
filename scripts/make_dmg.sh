#!/usr/bin/env bash
# Builds the app and packages it as dist/Locked-In-Reader-<version>.dmg
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -n "$(git status --porcelain)" ]; then
    echo "Warning: you have uncommitted changes. The DMG won't match your pushed code."
fi

./scripts/build_app.sh

APP="build/Locked In Reader.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
DMG="dist/Locked-In-Reader-$VERSION.dmg"

rm -rf build/dmg "$DMG"
mkdir -p build/dmg dist
cp -R "$APP" build/dmg/
ln -s /Applications build/dmg/Applications
diskutil image create from --format UDZO --volumeName "Locked In Reader" build/dmg "$DMG" >/dev/null

echo "Built $DMG"
