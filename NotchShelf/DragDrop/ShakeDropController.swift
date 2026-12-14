import AppKit
import os

/// Manages the lifecycle, positioning, and auto-dismissal of the Shake & Drop floating panel.
@MainActor
final class ShakeDropController {
    private let store: ShelfStore
    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "ShakeDropController")
    private var panel: ShakeDropPanel?
    private var dismissWorkItem: DispatchWorkItem?

    init(store: ShelfStore) {
        self.store = store
    }

    func showNear(mouseLocation: NSPoint) {
        guard store.settings.shakeToDropEnabled, !store.isDraggingOut else { return }

        if panel == nil {
            panel = ShakeDropPanel(
                onFilesDropped: { [weak self] urls in
                    self?.store.add(urls: urls)
                    self?.hide()
                },
                onTextDropped: { [weak self] text in
                    self?.store.addNote(text)
                    self?.hide()
                },
                onCloseRequested: { [weak self] in
                    self?.hide()
                }
            )
        }

        guard let panel else { return }

        let frame = computeFrame(near: mouseLocation)
        panel.setFrame(frame, display: true)
        panel.viewModel.isDropTargeted = false
        panel.viewModel.isVisible = false
        panel.orderFrontRegardless()

        DispatchQueue.main.async {
            panel.viewModel.isVisible = true
        }

        scheduleAutoDismiss(after: 10.0)
        logger.debug("Displayed ShakeDropPanel near (\(Int(mouseLocation.x)), \(Int(mouseLocation.y)))")
    }

    func hide() {
        dismissWorkItem?.cancel()
        dismissWorkItem = nil
        guard let panel, panel.isVisible else { return }

        panel.viewModel.isVisible = false
        panel.viewModel.isDropTargeted = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak panel] in
            panel?.orderOut(nil)
        }
    }

    private func scheduleAutoDismiss(after seconds: TimeInterval) {
        dismissWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if self.panel?.viewModel.isDropTargeted == false {
                self.hide()
            }
        }
        dismissWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
    }

    private func computeFrame(near point: NSPoint) -> NSRect {
        let size = ShakeDropPanel.panelSize
        let screen = NSScreen.screens.first(where: { NSMouseInRect(point, $0.frame, false) })
            ?? ScreenGeometry.targetScreen()
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)

        let rawX = round(point.x - size.width / 2)
        let rawY = round(point.y - size.height - 28)

        let clampedX = min(max(rawX, visible.minX + 12), visible.maxX - size.width - 12)
        let clampedY = min(max(rawY, visible.minY + 12), visible.maxY - size.height - 12)

        return NSRect(x: clampedX, y: clampedY, width: size.width, height: size.height)
    }
}
