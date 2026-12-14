import SwiftUI

/// Entry point for NotchShelf, running as a menu bar agent without a default main window.
@main
struct NotchShelfApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("NotchShelf", systemImage: "tray.and.arrow.down.fill") {
            Button("Toggle Shelf") {
                appDelegate.toggleShelf()
            }

            Button("Clear All") {
                appDelegate.clearAll()
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
