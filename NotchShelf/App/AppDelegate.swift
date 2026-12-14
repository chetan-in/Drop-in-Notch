import AppKit
import Combine
import os
import SwiftUI

/// Manages the `NotchPanel` lifecycle, `ShelfStore`, multi-monitor updates, Finder Services, and `DragMonitor`.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, ObservableObject {
    let store = ShelfStore()

    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "AppDelegate")
    private var notchPanel: NotchPanel?
    private var settingsWindow: NSWindow?
    private var shakeDropController: ShakeDropController?
    private var dragMonitor: DragMonitor?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()

        guard let screen = store.activeScreen ?? ScreenGeometry.targetScreen() else {
            logger.error("No NSScreen available at launch; NotchPanel not created.")
            return
        }

        let rootView = NotchContainerView(
            store: store,
            settings: store.settings,
            onOpenSettings: { [weak self] in
                self?.openSettings()
            }
        )
        let panel = NotchPanel(screen: screen, rootView: rootView)
        panel.configureDropHandlers(
            onDropTargetedChanged: { [weak self] targeted in
                self?.store.isDropTargeted = targeted
            },
            onFilesDropped: { [weak self] urls in
                self?.store.add(urls: urls)
                self?.store.isDropTargeted = false
            },
            onTextDropped: { [weak self] text in
                self?.store.addNote(text)
                self?.store.isDropTargeted = false
            }
        )
        panel.orderFrontRegardless()
        notchPanel = panel

        observeStore()
        observeScreenChanges()

        let shakeController = ShakeDropController(store: store)
        shakeDropController = shakeController

        let monitor = DragMonitor(store: store) { [weak self] location in
            self?.shakeDropController?.showNear(mouseLocation: location)
        }
        monitor.start()
        dragMonitor = monitor

        logger.info("NotchShelf launched on screen: \(screen.localizedName, privacy: .public), hasNotch: \(ScreenGeometry.hasNotch(on: screen))")
    }

    func applicationWillTerminate(_ notification: Notification) {
        dragMonitor?.stop()
    }

    func openSettings() {
        if let settingsWindow {
            settingsWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView(
            store: store,
            settings: store.settings,
            onClose: { [weak self] in
                self?.settingsWindow?.orderOut(nil)
            }
        )
        let hostingController = NSHostingController(rootView: settingsView)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 540),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.contentViewController = hostingController
        window.title = "NotchShelf Settings"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow = window
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if sender === settingsWindow {
            sender.orderOut(nil)
            return false
        }
        return true
    }

    /// Finder / macOS Services entry point for right-click -> Services -> "Add to NotchShelf".
    @objc func addToNotch(
        _ pboard: NSPasteboard,
        userData: String?,
        error: AutoreleasingUnsafeMutablePointer<NSString?>
    ) {
        if let urls = pboard.readObjects(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        ) as? [URL], !urls.isEmpty {
            store.add(urls: urls)
            logger.info("Added \(urls.count) item(s) via Finder Services.")
            return
        }

        if let text = pboard.string(forType: .string),
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            store.addNote(text)
            logger.info("Added text note via macOS Services.")
        }
    }

    private func observeStore() {
        store.$isExpanded
            .removeDuplicates()
            .sink { [weak self] expanded in
                guard let self else { return }
                if !expanded {
                    self.store.isEditingNote = false
                }
                self.repositionPanel(isExpanded: expanded)
            }
            .store(in: &cancellables)

        store.$isEditingNote
            .removeDuplicates()
            .sink { [weak self] editing in
                guard let self, let panel = self.notchPanel else { return }
                panel.allowsKeyInput = editing
                if editing {
                    panel.makeKey()
                }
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
