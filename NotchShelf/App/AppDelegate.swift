import AppKit
import Combine
import os
import SwiftUI

/// Manages the `NotchPanel` lifecycle, `ShelfStore`, and global `DragMonitor`.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    let store = ShelfStore()

    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "AppDelegate")
    private var notchPanel: NotchPanel?
    private var dragMonitor: DragMonitor?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        guard let screen = ScreenGeometry.targetScreen() else {
            logger.error("No NSScreen available at launch; NotchPanel not created.")
            return
        }

        let rootView = NotchContainerView(store: store, screen: screen)
        let panel = NotchPanel(screen: screen, rootView: rootView)
        panel.orderFrontRegardless()
        notchPanel = panel

        observeStore()

        let monitor = DragMonitor(store: store)
        monitor.start()
        dragMonitor = monitor

        logger.info("NotchShelf launched on screen: \(screen.localizedName, privacy: .public), hasNotch: \(ScreenGeometry.hasNotch(on: screen))")
    }

    func applicationWillTerminate(_ notification: Notification) {
        dragMonitor?.stop()
    }

    private func observeStore() {
        store.$isExpanded
            .removeDuplicates()
            .sink { [weak self] expanded in
                guard let self else { return }
                if let screen = ScreenGeometry.targetScreen() {
                    self.notchPanel?.position(on: screen, isExpanded: expanded)
                } else {
                    self.notchPanel?.updateHitRect(isExpanded: expanded)
                }
            }
            .store(in: &cancellables)
    }
}
