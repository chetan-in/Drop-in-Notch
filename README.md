# NotchShelf

A lightweight, native macOS utility that turns your MacBook hardware notch (or top-center screen edge on non-notch displays) into a temporary holding shelf for files, folders, and text notes.

![NotchShelf Overview](docs/images/notch-overview.png)

---

## Features

- **Hardware Notch & Fallback Pill:** Aligns flush with the MacBook notch using `NSScreen` safe-area and auxiliary top-area geometry, with a sleek top-center fallback pill on external monitors.
- **Non-Activating Overlay:** Built on a transparent, fixed-frame `NSPanel` (`.nonactivatingPanel`) with click-through hit-testing so hovering or dropping never steals focus from your active app.
- **Drag-In & Native Drag-Out:** Drag multiple files or folders from Finder, browsers, Slack, or Mail onto the notch, preview them with async `QLThumbnailGenerator` thumbnails, and drag them out anywhere (auto-removing on successful drop by default).
- **Text Notes & Clipboard Shelf:** Switch between **Files** and **Notes** tabs—paste from clipboard, type quick notes inline, or drag selected text onto the notch, then click to copy or drag text out.
- **File-Type Grouping:** Automatically groups items by type (`Folders`, `Images`, `Documents`, `Media`, `Archives`, `Other`) into overlapped thumbnail stacks that expand on click and close when emptied.
- **Shake & Drop Window:** Shake a dragged file or folder back and forth to pop open a floating **Shake & Drop** window near your cursor showing all parked items, staying open until closed via its top-left **X** button.
- **Continuous Edge Glow & Themes:** When items are parked in the notch, the edges pulse with a customizable fade-and-glow animation (color, size, opacity, speed, duration, delay, offset) and theme presets (`Obsidian`, `Midnight`, `Graphite`, `Emerald`).
- **Finder Right-Click Service & Persistence:** Persists file references across restarts via Security-Scoped Bookmarks in `UserDefaults` (never duplicating files), and supports Finder **Services → Add to NotchShelf**.

![Groups and Shake & Drop](docs/images/groups-and-shake.gif)

[Watch full MP4 demo](docs/images/groups-and-shake.mp4)

---

## How It Works

```text
NotchShelf/
├── App/
│   ├── NotchShelfApp.swift        # @main SwiftUI MenuBarExtra agent
│   └── AppDelegate.swift          # Panel lifecycle, NSServices, Settings window
├── Window/
│   ├── NotchPanel.swift           # Non-activating NSPanel + hit-test & drop routing
│   ├── ShakeDropPanel.swift       # Floating Shake & Drop NSPanel
│   └── ScreenGeometry.swift       # NSScreen notch & fallback geometry math
├── DragDrop/
│   ├── DragMonitor.swift          # Throttled hover, drag-polling & shake detection
│   ├── DropZoneView.swift         # NSDraggingDestination for files, folders & text
│   └── ShakeDropController.swift  # Positions & manages the Shake & Drop popup
├── Models/
│   ├── ShelfItem.swift            # File URL + security-scoped bookmark reference
│   ├── ShelfItem+Category.swift   # UTType file-type categorization
│   ├── TextNote.swift             # Codable clipboard/text note model
│   ├── ShelfSettings.swift        # UserDefaults-backed theme, glow & behavior settings
│   └── ShelfStore.swift           # @MainActor state & persistence store
├── Views/
│   ├── NotchContainerView.swift   # Spring-animated notch container, tabs & glow
│   ├── ShelfItemCard.swift        # Thumbnail card + native NSDraggingSource drag-out
│   ├── ShelfGroupCard.swift       # Overlapped stack card for grouped file types
│   ├── TextNoteCard.swift         # One-click copy & drag-out note card
│   └── SettingsView.swift         # Theme, glow & behavior settings UI
└── Services/
    └── ThumbnailService.swift     # Async QuickLook thumbnail generator & cache
```

1. **Proximity & Shake Detection:** `DragMonitor` uses throttled `NSEvent` monitors (plus live `NSEvent.mouseLocation` polling only while the left mouse button is held down) to expand the notch on approach or open `ShakeDropPanel` on a horizontal shake.
2. **Reference-Only Storage:** Dropped files are never copied; `ShelfStore` stores standardized `URL`s and Security-Scoped Bookmarks in `UserDefaults`.
3. **Click Pass-Through:** `NotchHitTestView` ignores clicks outside the collapsed notch pill so menu bar items and underlying windows remain clickable.

---

## Requirements

- **macOS 13.0+** (Ventura or newer)
- **Swift 5.9+** (or Xcode / Command Line Tools)

---

## Running Locally

```zsh
swift run
```

### Installing as a `.app` Bundle (for Finder Right-Click Services & Launch at Login)

```zsh
./scripts/bundle-app.sh
rm -rf /Applications/NotchShelf.app && cp -R .build/NotchShelf.app /Applications/NotchShelf.app
/System/Library/CoreServices/pbs -flush
open /Applications/NotchShelf.app
```

Once installed in `/Applications`, right-clicking any file or folder in Finder exposes **Services → Add to NotchShelf**.

### Creating the Installer (`.dmg`)

```zsh
./scripts/create-installer.sh
open dist/NotchShelf-0.1.0.dmg
```

This builds the release `NotchShelf.app` bundle (with `AppIcon.icns`) and packages it into `dist/NotchShelf-0.1.0.dmg` alongside an `Applications` shortcut for drag-and-drop installation.
