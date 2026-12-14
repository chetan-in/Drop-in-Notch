import AppKit
import os

/// Monitors global mouse movement and drag gestures near the notch to expand and collapse the shelf.
@MainActor
final class DragMonitor {
    private let store: ShelfStore
    private let onShakeDetected: ((NSPoint) -> Void)?
    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "DragMonitor")

    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var activeDragTimer: Timer?
    private var lastCheckTime: CFTimeInterval = 0
    private var collapseWorkItem: DispatchWorkItem?

    // Shake detection state while left mouse button is held down.
    private var lastShakeSamplePoint: NSPoint?
    private var lastHorizontalDirection: Int = 0
    private var reversalTimestamps: [CFTimeInterval] = []
    private var lastShakeTriggerTime: CFTimeInterval = 0

    /// Minimum interval between proximity evaluations (~33 Hz) to keep idle CPU near zero.
    private let throttleInterval: CFTimeInterval = 0.03
    private let collapseDelay: TimeInterval = 0.25

    init(store: ShelfStore, onShakeDetected: ((NSPoint) -> Void)? = nil) {
        self.store = store
        self.onShakeDetected = onShakeDetected
    }

    func start() {
        guard globalMonitor == nil, localMonitor == nil else { return }

        let mask: NSEvent.EventTypeMask = [
            .leftMouseDown,
            .leftMouseDragged,
            .mouseMoved,
            .leftMouseUp
        ]

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handle(event: event)
            }
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handle(event: event)
            }
            return event
        }

        logger.info("DragMonitor started.")
    }

    func stop() {
        stopActiveDragTimer()
        collapseWorkItem?.cancel()
        collapseWorkItem = nil

        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }

        logger.info("DragMonitor stopped.")
    }

    private func handle(event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            // Finder/CoreDrag sessions often suppress global .leftMouseDragged events;
            // poll NSEvent.mouseLocation only while the left mouse button is held down.
            startActiveDragTimer()
            return
        case .leftMouseUp:
            stopActiveDragTimer()
            if store.isDraggingOut {
                store.isDraggingOut = false
            }
            evaluateProximity(isDragging: false, force: true)
            return
        default:
            break
        }

        let now = CACurrentMediaTime()
        guard now - lastCheckTime >= throttleInterval else { return }
        lastCheckTime = now

        let isDragging = event.type == .leftMouseDragged || (NSEvent.pressedMouseButtons & 1) != 0
        evaluateProximity(isDragging: isDragging, force: false)
    }

    private func startActiveDragTimer() {
        guard activeDragTimer == nil else { return }
        let timer = Timer.scheduledTimer(withTimeInterval: throttleInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let isLeftButtonPressed = (NSEvent.pressedMouseButtons & 1) != 0
                if !isLeftButtonPressed {
                    self.stopActiveDragTimer()
                    self.evaluateProximity(isDragging: false, force: true)
                    return
                }
                self.evaluateProximity(isDragging: true, force: false)
                self.evaluateShake(at: NSEvent.mouseLocation)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        activeDragTimer = timer
    }

    private func stopActiveDragTimer() {
        activeDragTimer?.invalidate()
        activeDragTimer = nil
        resetShakeState()
    }

    private func resetShakeState() {
        lastShakeSamplePoint = nil
        lastHorizontalDirection = 0
        reversalTimestamps.removeAll()
    }

    private func evaluateShake(at location: NSPoint) {
        guard store.settings.shakeToDropEnabled, !store.isDraggingOut else {
            resetShakeState()
            return
        }

        let now = CACurrentMediaTime()
        if now - lastShakeTriggerTime < 1.2 {
            return
        }

        guard let previous = lastShakeSamplePoint else {
            lastShakeSamplePoint = location
            return
        }

        let dx = location.x - previous.x
        let dy = location.y - previous.y
        // Require intentional horizontal movement amplitude to avoid jitter false positives.
        guard abs(dx) >= 14, abs(dx) >= abs(dy) * 0.6 else {
            return
        }

        lastShakeSamplePoint = location
        let direction = dx > 0 ? 1 : -1

        if lastHorizontalDirection != 0 && direction != lastHorizontalDirection {
            reversalTimestamps.append(now)
            reversalTimestamps.removeAll { now - $0 > 0.55 }

            if reversalTimestamps.count >= 3 {
                lastShakeTriggerTime = now
                resetShakeState()
                onShakeDetected?(location)
            }
        }

        lastHorizontalDirection = direction
    }

    private func evaluateProximity(isDragging: Bool, force: Bool) {
        let mouseLocation = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) })
            ?? ScreenGeometry.targetScreen() else {
            return
        }

        if !store.isExpanded {
            store.updateActiveScreen(screen)
        }

        let targetScreen = store.activeScreen ?? screen
        let panelFrame = ScreenGeometry.panelFrame(on: targetScreen)
        let collapsedLocal = ScreenGeometry.collapsedRect(
            on: targetScreen,
            in: NSRect(origin: .zero, size: panelFrame.size)
        )
        let collapsedScreenRect = NSRect(
            x: panelFrame.minX + collapsedLocal.minX,
            y: panelFrame.minY + collapsedLocal.minY,
            width: collapsedLocal.width,
            height: collapsedLocal.height
        )

        let triggerMarginX: CGFloat = isDragging ? 44 : 8
        let triggerMarginY: CGFloat = isDragging ? 36 : 8
        let triggerRect = collapsedScreenRect.insetBy(dx: -triggerMarginX, dy: -triggerMarginY)

        if store.isExpanded {
            let keepOpenRect = panelFrame.insetBy(dx: -12, dy: -12)
            if keepOpenRect.contains(mouseLocation) || store.isDropTargeted || store.isDraggingOut || store.isEditingNote {
                cancelScheduledCollapse()
            } else {
                scheduleCollapse(immediate: force)
            }
        } else if triggerRect.contains(mouseLocation) {
            if isDragging && !store.settings.autoExpandOnDrag {
                return
            }
            cancelScheduledCollapse()
            store.setExpanded(true)
        }
    }

    private func scheduleCollapse(immediate: Bool) {
        if immediate {
            cancelScheduledCollapse()
            if !store.isDropTargeted && !store.isDraggingOut && !store.isEditingNote {
                store.setExpanded(false)
            }
            return
        }

        guard collapseWorkItem == nil else { return }
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.collapseWorkItem = nil
            if !self.store.isDropTargeted && !self.store.isDraggingOut && !self.store.isEditingNote {
                self.store.setExpanded(false)
            }
        }
        collapseWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + collapseDelay, execute: workItem)
    }

    private func cancelScheduledCollapse() {
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
    }
}
