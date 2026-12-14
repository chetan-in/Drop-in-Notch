# Active Implementation Tasks

## Milestone 1: Project Skeleton & Notch Window
- [x] Initialize macOS SwiftUI app project (disable default main window; run as `LSUIElement` / menu bar agent).
- [x] Create `NotchPanel` (`NSPanel` subclass with `.nonactivatingPanel`, transparent background, and `.screenSaver` level).
- [x] Implement `ScreenGeometry` to detect notch dimensions and compute collapsed/expanded frames (with non-notch fallback).
- [x] Add `MenuBarExtra` with "Toggle Shelf", "Clear All", and "Quit" actions.

## Milestone 2: Expand/Collapse & Drag-In
- [x] Build `NotchContainerView` with smooth SwiftUI spring animations between collapsed pill and expanded shelf.
- [x] Implement `DragMonitor` using `NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged, .mouseMoved])` to expand when hovering or dragging near the notch.
- [x] Implement `DropZoneView` (`NSDraggingDestination`) to accept multiple files and folders (`NSPasteboard.PasteboardType.fileURL`).
- [x] Create `ShelfItem` and `ShelfStore` to hold dropped URLs and handle duplicate prevention.

## Milestone 3: Thumbnails & Drag-Out
- [x] Build `ThumbnailService` using `QLThumbnailGenerator` for crisp async file/folder previews.
- [x] Build `ShelfItemCard` displaying thumbnail, truncated filename, and a hover "X" remove button.
- [x] Enable native drag-out from `ShelfItemCard` (`onDrag` / `NSDraggingSession`) so items can be dropped into Finder, Chrome, or Slack.
- [x] Add option to auto-remove items after dragging out (configurable toggle).

## Milestone 4: Polish & Persistence
- [x] Persist shelf items across app restarts using Security-Scoped Bookmarks in `UserDefaults`.
- [x] Handle multi-monitor setups (follow active screen or primary screen cleanly).
- [x] Add empty state UI and visual drop highlight when dragging files over the expanded notch.

## Milestone 5: New Feature & UI Refresh
- [x] Add feature to add text notes to the shelf like clipboard.
- [x] Add a tab to switch between files and text notes.
- [x] When right click on file or folder show option to add them to the notch.
- [x] When item is in the notch make edges of the notch glow for 2 secs with animation.


