import SwiftUI

/// Entry point for NotchShelf, running as a menu bar agent without a default main window.
@main
struct NotchShelfApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("NotchShelf", systemImage: "tray.and.arrow.down.fill") {
            Button("Toggle Shelf") {
                appDelegate.store.toggleExpanded()
            }

            Button("Clear All") {
                appDelegate.store.clearAll()
            }
            .disabled(appDelegate.store.items.isEmpty)

            Toggle(
                "Auto-Remove After Drag",
                isOn: Binding(
                    get: { appDelegate.store.autoRemoveOnDragOut },
                    set: { appDelegate.store.autoRemoveOnDragOut = $0 }
                )
            )

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
