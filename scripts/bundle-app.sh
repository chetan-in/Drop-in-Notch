#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$ROOT_DIR/.build/NotchShelf.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

cd "$ROOT_DIR"
swift build -c release

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR"

cp "$ROOT_DIR/.build/release/NotchShelf" "$MACOS_DIR/NotchShelf"
cp "$ROOT_DIR/NotchShelf/Info.plist" "$CONTENTS_DIR/Info.plist"
chmod +x "$MACOS_DIR/NotchShelf"

echo "Built $APP_DIR"
echo "To enable Finder right-click -> Services -> 'Add to NotchShelf', install to /Applications and refresh Services:"
echo "  rm -rf /Applications/NotchShelf.app && cp -R \"$APP_DIR\" /Applications/NotchShelf.app"
echo "  /System/Library/CoreServices/pbs -flush"
echo "  open /Applications/NotchShelf.app"
