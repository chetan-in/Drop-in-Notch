This app will help to store the files and folders in the drop-in notch of the MacOS system tray. It should be a simple app that can be used to store the files and folders in the drop-in notch of the MacOS system tray. It should be a simple app that can be used to store the files and folders in the drop-in notch of the MacOS system tray. 
It will use Swift + SwiftUI (with AppKit NSPanel) for the UI. 
# Project Overview: Mac Notch File Shelf

## Goal
Build a lightweight, native macOS utility that turns the MacBook hardware notch into a temporary holding shelf for files and folders, allowing users to drag items in from Finder or other apps and drag them out elsewhere later.

## Target Platform & Stack
- **OS:** macOS 13.0+ (Ventura and newer)
- **Language:** Swift 5.9+
- **UI Framework:** SwiftUI (animations, shelf grid, menu bar settings)
- **Window & System Layer:** AppKit (`NSPanel`, `NSScreen`, `NSEvent`, `NSDraggingDestination`)
- **Thumbnails:** `QuickLookThumbnailing` (`QLThumbnailGenerator`)
- **Storage:** In-memory state + `UserDefaults` with Security-Scoped Bookmarks (references original files; does not duplicate large files)

## Core Rules & Constraints
1. **Non-Activating Window:** Hovering or dropping into the notch must NOT steal focus from the user's active app.
2. **No File Duplication:** Store file/folder references (`URL`) and security-scoped bookmarks rather than copying files into app storage.
3. **Graceful Fallback:** On external monitors or Macs without a hardware notch, anchor a sleek pill at the top-center of the active screen.
4. **Low Footprint:** Keep idle memory under ~30 MB and zero CPU usage when collapsed.

## Definition of Done (MVP)
- [ ] Floating pill/overlay aligns cleanly with the MacBook notch.
- [ ] Dragging files/folders near the top-center expands the notch drop zone automatically.
- [ ] Dropped items display native macOS thumbnails and filenames.
- [ ] Users can drag items out of the notch into Finder, browsers, Slack, WhatsApp or Mail.
- [ ] Users can remove individual items or clear the entire shelf.
- [ ] Menu bar icon provides quick access to Clear Shelf, Launch at Login, and Quit.

