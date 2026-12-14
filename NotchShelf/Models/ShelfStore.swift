import AppKit
import Foundation
import os

/// Central observable state for shelf items, expansion state, and drop-target feedback.
@MainActor
final class ShelfStore: ObservableObject {
    @Published private(set) var items: [ShelfItem] = []
    @Published var isExpanded: Bool = false
    @Published var isDropTargeted: Bool = false
    @Published var autoRemoveOnDragOut: Bool {
        didSet {
            UserDefaults.standard.set(autoRemoveOnDragOut, forKey: Self.autoRemoveKey)
        }
    }

    private static let autoRemoveKey = "NotchShelf.autoRemoveOnDragOut"
    private let thumbnailService = ThumbnailService()
    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "ShelfStore")

    init() {
        self.autoRemoveOnDragOut = UserDefaults.standard.bool(forKey: Self.autoRemoveKey)
    }

    /// Adds file/folder URLs to the shelf, skipping any standardized URL already present.
    func add(urls: [URL]) {
        guard !urls.isEmpty else { return }

        var existingURLs = Set(items.map { $0.url.standardizedFileURL })
        var addedItems: [ShelfItem] = []

        for rawURL in urls {
            let normalized = rawURL.standardizedFileURL
            guard normalized.isFileURL, !existingURLs.contains(normalized) else {
                continue
            }
            existingURLs.insert(normalized)
            let placeholder = thumbnailService.cachedOrPlaceholderIcon(for: normalized)
            let item = ShelfItem(url: normalized, thumbnail: placeholder)
            items.append(item)
            addedItems.append(item)
        }

        if !addedItems.isEmpty {
            logger.info("Added \(addedItems.count) item(s) to shelf; total: \(self.items.count)")
            for item in addedItems {
                loadThumbnail(for: item)
            }
        }
    }

    private func loadThumbnail(for item: ShelfItem) {
        thumbnailService.generateThumbnail(for: item.url) { [weak self] image in
            guard let self,
                  let index = self.items.firstIndex(where: { $0.id == item.id }) else {
                return
            }
            self.items[index].thumbnail = image
        }
    }

    /// Removes the item when a native drag-out succeeds and auto-remove is enabled.
    func handleDragOutCompleted(for id: UUID, operation: NSDragOperation) {
        guard autoRemoveOnDragOut, !operation.isEmpty else { return }
        remove(id: id)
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
