# Project Rules: Mac Notch File Shelf

## 1. Workflow & Plan Discipline
- Always read `todo/00-overview.md`, `todo/01-architecture.md`, and `todo/02-tasks.md` before proposing or writing code.
- Work on **one milestone or task at a time**. Propose an implementation plan and wait for confirmation before creating or editing multiple files.
- After completing and verifying a task, mark its checkbox `[x]` in `todo/02-tasks.md`.

## 2. Tech Stack & Platform Constraints
- **Language & Deployment:** Swift 5.9+, targeting **macOS 13.0+**. Do not introduce third-party dependencies (CocoaPods/SPM) unless explicitly approved.
- **UI & Windowing:** Use **SwiftUI** for views and animations, and **AppKit** (`NSPanel`, `NSScreen`, `NSView`) for window positioning, hit-testing, and system drag-and-drop.
- **No Web Wrappers or Cross-Platform UI:** Never use `UIKit`, `WebView`, or Electron-style workarounds.

## 3. Notch Window & Animation Guardrails
- **Fixed-Size Panel, SwiftUI-Driven Expansion:** Keep `NotchPanel` at a fixed transparent frame sized for the maximum expanded state, and animate the visible pill/shelf exclusively inside SwiftUI using spring animations. Never animate `NSWindow.frame` with `NSAnimationContext` alongside SwiftUI transitions (prevents jitter and layout thrash).
- **Pass-Through Clicks When Collapsed:** Ensure transparent areas outside the collapsed notch pill ignore mouse events (`ignoresMouseEvents` or custom `NSView.hitTest`) so menu bar icons and underlying apps remain clickable.
- **Non-Activating Behavior:** Configure `NotchPanel` with `.nonactivatingPanel` and `.canJoinAllSpaces` / `.fullScreenAuxiliary` so hovering or dropping files never steals focus from the active application.
- **Coordinate Spaces:** Isolate `NSScreen` geometry math inside `ScreenGeometry.swift`. Remember AppKit uses bottom-left origin while CoreGraphics uses top-left origin.

## 4. Concurrency, Performance & File Safety
- **MainActor Isolation:** Mark all UI, `NSPanel`, `ShelfStore`, and event-monitor state updates with `@MainActor`.
- **Event Throttling:** Throttle global `mouseMoved` / `leftMouseDragged` proximity checks so idle CPU usage stays near zero.
- **Reference-Only Storage:** Never copy or duplicate dropped user files into Application Support or temp directories. Store `URL` references and Security-Scoped Bookmarks only.
- **Memory Management:** Use `[weak self]` inside `NSEvent` global/local monitor closures and `QLThumbnailGenerator` completion handlers.

## 5. Code Style & Organization
- Keep files small and focused on one responsibility matching the folder structure in `todo/01-architecture.md`.
- Avoid catch-all `Utils` or `Helpers` files; place extensions in `Type+Feature.swift` files.
- Use `os.Logger` instead of `print()` for debugging output.
