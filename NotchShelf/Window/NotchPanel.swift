import AppKit
import SwiftUI

/// Custom container `NSView` that passes clicks outside the active pill/shelf rect through to underlying windows
/// while acting as the ancestor `NSDraggingDestination` for the entire shelf.
@MainActor
final class NotchHitTestView: DropTargetNSView {
    var activeHitRect: NSRect = .zero

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard activeHitRect.contains(point) else {
            return nil
        }
        return super.hitTest(point)
    }
}

/// Non-activating, transparent `NSPanel` fixed at the maximum expanded shelf size.
/// Visible expansion and collapse are driven exclusively inside SwiftUI.
@MainActor
final class NotchPanel: NSPanel {
    private let hitTestContainer = NotchHitTestView()
    private var hostingView: NSHostingView<AnyView>?
    private weak var currentScreen: NSScreen?

    /// Only enabled briefly while typing an inline text note so normal hover/drop never steals focus.
    var allowsKeyInput: Bool = false

    override var canBecomeKey: Bool { allowsKeyInput }
    override var canBecomeMain: Bool { false }

    init<Content: View>(screen: NSScreen, rootView: Content) {
        let frame = ScreenGeometry.panelFrame(on: screen)
        super.init(
            contentRect: frame,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        self.currentScreen = screen
        configurePanel()
        installRootView(rootView)
        updateHitRect(isExpanded: false)
    }

    private func configurePanel() {
        isFloatingPanel = true
        // Must stay below kCGDraggingWindowLevel (500) so CoreDrag delivers NSDraggingDestination events,
        // while sitting above the menu bar (.statusBar = 25).
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovableByWindowBackground = false
        hidesOnDeactivate = false
        ignoresMouseEvents = false
        animationBehavior = .none
    }

    private func installRootView<Content: View>(_ rootView: Content) {
        let hosting = NSHostingView(rootView: AnyView(rootView))
        hosting.translatesAutoresizingMaskIntoConstraints = false

        hitTestContainer.frame = NSRect(origin: .zero, size: frame.size)
        hitTestContainer.autoresizingMask = [.width, .height]
        hitTestContainer.addSubview(hosting)

        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: hitTestContainer.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: hitTestContainer.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: hitTestContainer.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: hitTestContainer.bottomAnchor)
        ])

        contentView = hitTestContainer
        self.hostingView = hosting
    }

    /// Configures file and text drop callbacks on the panel's root `DropTargetNSView`.
    func configureDropHandlers(
        onDropTargetedChanged: @escaping (Bool) -> Void,
        onFilesDropped: @escaping ([URL]) -> Void,
        onTextDropped: @escaping (String) -> Void
    ) {
        hitTestContainer.onDropTargetedChanged = onDropTargetedChanged
        hitTestContainer.onFilesDropped = onFilesDropped
        hitTestContainer.onTextDropped = onTextDropped
    }

    /// Updates the panel's target screen without animating `NSWindow.frame`.
    func position(on screen: NSScreen, isExpanded: Bool) {
        currentScreen = screen
        let targetFrame = ScreenGeometry.panelFrame(on: screen)
        if frame != targetFrame {
            setFrame(targetFrame, display: true)
        }
        updateHitRect(isExpanded: isExpanded)
    }

    /// Updates the interactive hit-test region so transparent areas outside the pill/shelf pass clicks through.
    func updateHitRect(isExpanded: Bool) {
        ignoresMouseEvents = !isExpanded
        let bounds = hitTestContainer.bounds
        if isExpanded {
            hitTestContainer.activeHitRect = ScreenGeometry.expandedRect(in: bounds)
        } else if let screen = currentScreen ?? ScreenGeometry.targetScreen() {
            hitTestContainer.activeHitRect = ScreenGeometry.collapsedRect(on: screen, in: bounds)
        } else {
            hitTestContainer.activeHitRect = .zero
        }
    }
}
