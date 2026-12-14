import Foundation
import os

/// Central observable state for shelf items, expansion state, and drop-target feedback.
@MainActor
final class ShelfStore: ObservableObject {
    @Published private(set) var items: [ShelfItem] = []
    @Published var isExpanded: Bool = false
    @Published var isDropTargeted: Bool = false

    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "ShelfStore")

    /// Adds file/folder URLs to the shelf, skipping any standardized URL already present.
    func add(urls: [URL]) {
        guard !urls.isEmpty else { return }

        var existingURLs = Set(items.map { $0.url.standardizedFileURL })
        var addedCount = 0

        for rawURL in urls {
            let normalized = rawURL.standardizedFileURL
            guard normalized.isFileURL, !existingURLs.contains(normalized) else {
                continue
            }
            existingURLs.insert(normalized)
            items.append(ShelfItem(url: normalized))
            addedCount += 1
        }

        if addedCount > 0 {
            logger.info("Added \(addedCount) item(s) to shelf; total: \(self.items.count)")
        }
    }

    /// Removes a single item by its identifier.
    func remove(id: UUID) {
        items.removeAll { $0.id == id }
        logger.info("Removed item \(id.uuidString, privacy: .public); total: \(self.items.count)")
    }

    /// Clears all items from the shelf.
    func clearAll() {
        guard !items.isEmpty else { return }
        items.removeAll()
        logger.info("Cleared all items from shelf.")
    }

    /// Updates the shelf expansion state.
    func setExpanded(_ expanded: Bool) {
        guard isExpanded != expanded else { return }
        isExpanded = expanded
    }

    /// Toggles the shelf expansion state.
    func toggleExpanded() {
        isExpanded.toggle()
    }
}
