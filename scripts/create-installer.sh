#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="0.1.0"
APP_NAME="NotchShelf.app"
DMG_NAME="NotchShelf-$VERSION.dmg"
STAGE_DIR="$ROOT_DIR/.build/dmg-stage"
DIST_DIR="$ROOT_DIR/dist"
DMG_PATH="$DIST_DIR/$DMG_NAME"

"$ROOT_DIR/scripts/bundle-app.sh"

rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR" "$DIST_DIR"

cp -R "$ROOT_DIR/.build/$APP_NAME" "$STAGE_DIR/$APP_NAME"
ln -s /Applications "$STAGE_DIR/Applications"

rm -f "$DMG_PATH"
hdiutil create \
    -volname "NotchShelf" \
    -srcfolder "$STAGE_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH"

rm -rf "$STAGE_DIR"
echo "Created installer DMG: $DMG_PATH"
