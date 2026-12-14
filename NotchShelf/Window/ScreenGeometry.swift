import AppKit

/// Isolates all `NSScreen` coordinate math (AppKit bottom-left origin) for the notch shelf.
@MainActor
struct ScreenGeometry {
    /// Maximum expanded size of the notch shelf; `NotchPanel` stays fixed at this size.
    static let expandedSize = CGSize(width: 440, height: 180)

    /// Fallback pill dimensions for displays without a hardware notch.
    static let fallbackPillSize = CGSize(width: 180, height: 28)

    /// Extra horizontal padding around the hardware notch so the collapsed pill peeks out subtly.
    private static let notchPillHorizontalPadding: CGFloat = 24

    /// Returns the preferred target screen (screen containing the mouse cursor, or main screen).
    static func targetScreen() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        if let hovered = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }) {
            return hovered
        }
        return NSScreen.main ?? NSScreen.screens.first
    }

    /// Returns `true` when the screen has a hardware notch (`safeAreaInsets.top > 0`).
    static func hasNotch(on screen: NSScreen) -> Bool {
        screen.safeAreaInsets.top > 0
    }

    /// Returns the hardware notch dimensions, or the fallback pill size on non-notch displays.
    static func notchSize(on screen: NSScreen) -> CGSize {
        guard hasNotch(on: screen) else {
            return fallbackPillSize
        }

        let topInset = screen.safeAreaInsets.top
        if let leftArea = screen.auxiliaryTopLeftArea,
           let rightArea = screen.auxiliaryTopRightArea {
            let computedWidth = screen.frame.width - (leftArea.width + rightArea.width)
            if computedWidth > 0 {
                return CGSize(width: computedWidth, height: topInset)
            }
        }

        return CGSize(width: fallbackPillSize.width, height: topInset)
    }

    /// Returns the fixed `NotchPanel` frame in AppKit screen coordinates, flush with the top-center of `screen`.
    static func panelFrame(on screen: NSScreen) -> NSRect {
        let size = expandedSize
        let originX = round(screen.frame.midX - size.width / 2)
        let originY = screen.frame.maxY - size.height
        return NSRect(x: originX, y: originY, width: size.width, height: size.height)
    }

    /// Returns the collapsed pill rect in `NotchPanel` local `NSView` coordinates (bottom-left origin).
    static func collapsedRect(on screen: NSScreen, in panelBounds: NSRect) -> NSRect {
        let notch = notchSize(on: screen)
        let width = min(panelBounds.width, notch.width + (hasNotch(on: screen) ? notchPillHorizontalPadding : 0))
        let height = min(panelBounds.height, notch.height)
        let originX = round(panelBounds.midX - width / 2)
        let originY = panelBounds.maxY - height
        return NSRect(x: originX, y: originY, width: width, height: height)
    }

    /// Returns the expanded shelf rect in `NotchPanel` local `NSView` coordinates (bottom-left origin).
    static func expandedRect(in panelBounds: NSRect) -> NSRect {
        panelBounds
    }
}
