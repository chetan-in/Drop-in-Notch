# System Architecture

## Folder Structure
```text
NotchShelf/
├── App/
│   ├── NotchShelfApp.swift        # Entry point + MenuBarExtra
│   └── AppDelegate.swift          # Manages NSPanel lifecycle & global monitors
├── Window/
│   ├── NotchPanel.swift           # Custom non-activating NSPanel subclass
│   └── ScreenGeometry.swift       # Calculates notch rect & fallback top-center rect
├── DragDrop/
│   ├── DragMonitor.swift          # Global mouse/drag proximity detection
│   └── DropZoneView.swift         # NSView handling NSDraggingDestination & drag-out
├── Models/
│   ├── ShelfItem.swift            # File URL, bookmark data, display name, thumbnail
│   └── ShelfStore.swift           # ObservableObject managing shelf state & persistence
├── Views/
│   ├── NotchContainerView.swift   # Expanded/collapsed SwiftUI spring container
│   └── ShelfItemCard.swift        # Thumbnail, filename, remove button, drag source
└── Services/
    └── ThumbnailService.swift     # Async QLThumbnailGenerator wrapper
```

## Window & Notch Positioning Logic
1. Read `NSScreen.main` (or screen under cursor).
2. Check `screen.safeAreaInsets.top > 0` to detect hardware notch.
3. Calculate notch width using `screen.frame.width - (auxiliaryTopLeftArea.width + auxiliaryTopRightArea.width)`.
4. Position `NotchPanel` at `.statusBar` or `.screenSaver` window level with `.nonactivatingPanel` and `.fullSizeContentView` style masks.

## Interaction Flow
```text
[User drags file in Finder]
       │
       ▼
[DragMonitor detects drag near top-center]
       │
       ▼
[NotchPanel expands smoothly via SwiftUI spring]
       │
       ▼
[User drops file -> DropZoneView extracts URLs -> ShelfStore adds ShelfItem]
       │
       ▼
[User hovers notch later -> drags ShelfItem out to target app]
```
