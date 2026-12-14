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

## Milestone 6: Settings
- [x] Add settings icon in the top right of the window. Click on setting icon will open a popup window to set the app setting.
- [x] Settings - Change the color theme of the app.
- [x] Settings - Change the color of the glow animation.
- [x] Settings - Change the size of the glow animation.
- [x] Settings - Change the opacity of the glow animation.
- [x] Settings - Change the glow animation speed.
- [x] Settings - Change the glow animation duration.
- [x] Settings - Change the glow animation delay.
- [x] Settings - Change the glow animation offset.
- [x] Settings - Toggle for Clear All icon in notch (with confirmation dialog).
- [x] Settings - Toggle for start on login.
- [x] Settings - Toggle for auto expand when dragging files over the expanded notch.
- [x] Settings - Toggle for auto hide when all items are removed from notch. 

## Milestone 7: Advanced Features Shake and Drop
- [x] Add option to group files by type (e.g., images, documents, etc.) on the notch.
- [x] Add shake and drop feature - When file or folder is picked and shaked the small window will open near the file/folder with animation and we can drop the file/folder in that window.
- [x] when we drop the file/folder in the drop window it should automatically be added to the notch.
- [x] Add Groups Feature - Same types should be in the same group and overlapped.
- [x] when click on the group it should expand and show all the items in the group.
- [x] when click on the x button it should remove the item from the group.
- [x] when all items are removed from the group it should close the group. 
- [x] there should be option to close the window using x button in the top left corner of the popped up window.
- [x] Give toggle button for this feature in the settings.
