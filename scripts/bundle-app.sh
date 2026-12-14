#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$ROOT_DIR/.build/NotchShelf.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

cd "$ROOT_DIR"
CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-module-cache}" swift build -c release --disable-sandbox

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$ROOT_DIR/.build/release/NotchShelf" "$MACOS_DIR/NotchShelf"
cp "$ROOT_DIR/NotchShelf/Info.plist" "$CONTENTS_DIR/Info.plist"
if [[ -f "$ROOT_DIR/NotchShelf/Resources/AppIcon.icns" ]]; then
    cp "$ROOT_DIR/NotchShelf/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi
chmod +x "$MACOS_DIR/NotchShelf"

echo "Built $APP_DIR"
echo "To enable Finder right-click -> Services -> 'Add to NotchShelf', install to /Applications and refresh Services:"
echo "  rm -rf /Applications/NotchShelf.app && cp -R \"$APP_DIR\" /Applications/NotchShelf.app"
echo "  /System/Library/CoreServices/pbs -flush"
echo "  open /Applications/NotchShelf.app"
