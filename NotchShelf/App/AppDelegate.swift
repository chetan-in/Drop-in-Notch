import AppKit
import os
import SwiftUI

/// Manages the `NotchPanel` lifecycle and menu bar agent activation policy.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    @Published var isExpanded: Bool = false

    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "AppDelegate")
    private var notchPanel: NotchPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        guard let screen = ScreenGeometry.targetScreen() else {
            logger.error("No NSScreen available at launch; NotchPanel not created.")
            return
        }

        let rootView = NotchMilestone1View(appDelegate: self, screen: screen)
        let panel = NotchPanel(screen: screen, rootView: rootView)
        panel.orderFrontRegardless()
        notchPanel = panel

        logger.info("NotchShelf launched on screen: \(screen.localizedName, privacy: .public), hasNotch: \(ScreenGeometry.hasNotch(on: screen))")
    }

    func toggleShelf() {
        isExpanded.toggle()
        if let screen = ScreenGeometry.targetScreen() {
            notchPanel?.position(on: screen, isExpanded: isExpanded)
        } else {
            notchPanel?.updateHitRect(isExpanded: isExpanded)
        }
        logger.info("Toggled shelf: isExpanded=\(self.isExpanded)")
    }

    func clearAll() {
        // ShelfStore is implemented in Milestone 2; log for Milestone 1 verification.
        logger.info("Clear All triggered from MenuBarExtra.")
    }
}

/// Minimal SwiftUI view for Milestone 1 to verify notch alignment, spring expansion, and hit-testing.
private struct NotchMilestone1View: View {
    @ObservedObject var appDelegate: AppDelegate
    let screen: NSScreen

    var body: some View {
        let collapsed = ScreenGeometry.collapsedRect(
            on: screen,
            in: NSRect(origin: .zero, size: ScreenGeometry.expandedSize)
        )

        ZStack(alignment: .top) {
            Color.clear

            RoundedRectangle(cornerRadius: appDelegate.isExpanded ? 20 : 12, style: .continuous)
                .fill(Color.black.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: appDelegate.isExpanded ? 20 : 12, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                )
                .frame(
                    width: appDelegate.isExpanded ? ScreenGeometry.expandedSize.width : collapsed.width,
                    height: appDelegate.isExpanded ? ScreenGeometry.expandedSize.height : collapsed.height
                )
                .overlay(alignment: .center) {
                    if appDelegate.isExpanded {
                        Text("NotchShelf (Milestone 1)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(.top, 20)
                    }
                }
                .animation(.spring(response: 0.32, dampingFraction: 0.8), value: appDelegate.isExpanded)
        }
        .frame(
            width: ScreenGeometry.expandedSize.width,
            height: ScreenGeometry.expandedSize.height,
            alignment: .top
        )
    }
}
