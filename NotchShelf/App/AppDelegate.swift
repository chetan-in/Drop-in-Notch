import AppKit
import Combine
import os
import SwiftUI

/// Manages the `NotchPanel` lifecycle, `ShelfStore`, multi-monitor updates, and global `DragMonitor`.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    let store = ShelfStore()

    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "AppDelegate")
    private var notchPanel: NotchPanel?
    private var dragMonitor: DragMonitor?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        guard let screen = store.activeScreen ?? ScreenGeometry.targetScreen() else {
            logger.error("No NSScreen available at launch; NotchPanel not created.")
            return
        }

        let rootView = NotchContainerView(store: store)
        let panel = NotchPanel(screen: screen, rootView: rootView)
        panel.configureDropHandlers(
            onDropTargetedChanged: { [weak self] targeted in
                self?.store.isDropTargeted = targeted
            },
            onFilesDropped: { [weak self] urls in
                self?.store.add(urls: urls)
                self?.store.isDropTargeted = false
            }
        )
        panel.orderFrontRegardless()
        notchPanel = panel

        observeStore()
        observeScreenChanges()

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
                self?.repositionPanel(isExpanded: expanded)
            }
            .store(in: &cancellables)

        store.$activeScreen
            .sink { [weak self] _ in
                guard let self else { return }
                self.repositionPanel(isExpanded: self.store.isExpanded)
            }
            .store(in: &cancellables)
    }

    private func observeScreenChanges() {
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    let target = ScreenGeometry.targetScreen()
                    self.store.updateActiveScreen(target)
                    self.repositionPanel(isExpanded: self.store.isExpanded)
                    self.logger.info("Screen parameters changed; repositioned NotchPanel.")
                }
            }
            .store(in: &cancellables)
    }

    private func repositionPanel(isExpanded: Bool) {
        if let screen = store.activeScreen ?? ScreenGeometry.targetScreen() {
            notchPanel?.position(on: screen, isExpanded: isExpanded)
        } else {
            notchPanel?.updateHitRect(isExpanded: isExpanded)
        }
    }
}
