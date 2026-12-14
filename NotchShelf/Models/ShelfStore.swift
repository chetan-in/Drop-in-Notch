import AppKit
import Foundation
import os

/// Active tab in the expanded notch shelf.
enum ShelfTab: String, CaseIterable {
    case files = "Files"
    case notes = "Notes"
}

/// Central observable state for shelf items, text notes, expansion state, active screen, and persistence.
@MainActor
final class ShelfStore: ObservableObject {
    @Published private(set) var items: [ShelfItem] = []
    @Published private(set) var notes: [TextNote] = []
    @Published var activeTab: ShelfTab = .files
    @Published var expandedGroupCategory: ShelfFileCategory?
    @Published var isExpanded: Bool = false
    @Published var isDropTargeted: Bool = false
    @Published var isDraggingOut: Bool = false
    @Published var isEditingNote: Bool = false
    @Published var activeScreen: NSScreen?
    @Published var autoRemoveOnDragOut: Bool {
        didSet {
            UserDefaults.standard.set(autoRemoveOnDragOut, forKey: Self.autoRemoveKey)
        }
    }

    var hasAnyContent: Bool {
        !items.isEmpty || !notes.isEmpty
    }

    let settings = ShelfSettings()

    private static let autoRemoveKey = "NotchShelf.autoRemoveOnDragOut"
    private static let bookmarksKey = "NotchShelf.savedBookmarks"
    private static let notesKey = "NotchShelf.savedNotes"

    private let thumbnailService = ThumbnailService()
    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "ShelfStore")
    private var activeSecurityScopedURLs: Set<URL> = []

    init() {
        if UserDefaults.standard.object(forKey: Self.autoRemoveKey) == nil {
            self.autoRemoveOnDragOut = true
        } else {
            self.autoRemoveOnDragOut = UserDefaults.standard.bool(forKey: Self.autoRemoveKey)
        }
        self.activeScreen = ScreenGeometry.targetScreen()
        restoreSavedItems()
        restoreSavedNotes()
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
            let bookmark = makeBookmark(for: normalized)
            let placeholder = thumbnailService.cachedOrPlaceholderIcon(for: normalized)
            let item = ShelfItem(url: normalized, bookmarkData: bookmark, thumbnail: placeholder)
            items.append(item)
            addedItems.append(item)
        }

        if !addedItems.isEmpty {
            activeTab = .files
            saveBookmarks()
            logger.info("Added \(addedItems.count) item(s) to shelf; total: \(self.items.count)")
            for item in addedItems {
                loadThumbnail(for: item)
            }
        }
    }

    /// Adds a text note to the shelf, avoiding exact consecutive duplicates.
    func addNote(_ rawText: String) {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard !notes.contains(where: { $0.text == trimmed }) else {
            activeTab = .notes
            return
        }

        notes.insert(TextNote(text: trimmed), at: 0)
        activeTab = .notes
        saveNotes()
        logger.info("Added text note to shelf; total notes: \(self.notes.count)")
    }

    /// Adds the current system clipboard text as a note if available.
    func pasteNoteFromClipboard() {
        guard let text = NSPasteboard.general.string(forType: .string) else { return }
        addNote(text)
    }

    /// Removes a text note by its identifier.
    func removeNote(id: UUID) {
        notes.removeAll { $0.id == id }
        saveNotes()
        logger.info("Removed text note \(id.uuidString, privacy: .public); total notes: \(self.notes.count)")
        autoHideIfNeeded()
    }

    /// Removes a single item by its identifier and closes the expanded group if it becomes empty.
    func remove(id: UUID) {
        if let index = items.firstIndex(where: { $0.id == id }) {
            let removedCategory = items[index].category
            let url = items[index].url
            stopAccessingIfNeeded(url: url)
            thumbnailService.removeCache(for: url)
            items.remove(at: index)
            saveBookmarks()

            if expandedGroupCategory == removedCategory &&
                !items.contains(where: { $0.category == removedCategory }) {
                expandedGroupCategory = nil
            }

            logger.info("Removed item \(id.uuidString, privacy: .public); total: \(self.items.count)")
            autoHideIfNeeded()
        }
    }

    /// Clears all files and notes from the shelf.
    func clearAll() {
        guard hasAnyContent else { return }
        for item in items {
            stopAccessingIfNeeded(url: item.url)
        }
        thumbnailService.clearCache()
        items.removeAll()
        notes.removeAll()
        expandedGroupCategory = nil
        saveBookmarks()
        saveNotes()
        logger.info("Cleared all files and notes from shelf.")
        autoHideIfNeeded()
    }

    private func autoHideIfNeeded() {
        if settings.autoHideWhenEmpty && !hasAnyContent {
            setExpanded(false)
        }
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

    /// Updates the active screen if it changed.
    func updateActiveScreen(_ screen: NSScreen?) {
        guard let screen else { return }
        if activeScreen !== screen {
            activeScreen = screen
        }
    }

    /// Removes the item when a native drag-out succeeds and auto-remove is enabled.
    func handleDragOutCompleted(for id: UUID, operation: NSDragOperation) {
        guard autoRemoveOnDragOut, !operation.isEmpty else { return }
        remove(id: id)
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

    private func makeBookmark(for url: URL) -> Data? {
        do {
            return try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
        } catch {
            logger.debug("Security-scoped bookmark fallback for \(url.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return try? url.bookmarkData(
                options: [],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
        }
    }

    private func saveBookmarks() {
        let encoded = items.compactMap(\.bookmarkData)
        UserDefaults.standard.set(encoded, forKey: Self.bookmarksKey)
    }

    private func saveNotes() {
        guard let data = try? JSONEncoder().encode(notes) else { return }
        UserDefaults.standard.set(data, forKey: Self.notesKey)
    }

    private func restoreSavedNotes() {
        guard let data = UserDefaults.standard.data(forKey: Self.notesKey),
              let decoded = try? JSONDecoder().decode([TextNote].self, from: data) else {
            return
        }
        notes = decoded
        if !decoded.isEmpty {
            logger.info("Restored \(decoded.count) text note(s).")
        }
    }

    private func restoreSavedItems() {
        guard let saved = UserDefaults.standard.array(forKey: Self.bookmarksKey) as? [Data],
              !saved.isEmpty else {
            return
        }

        var existingURLs = Set<URL>()
        var restored: [ShelfItem] = []
        var needsResave = false

        for data in saved {
            guard let (resolvedURL, isStale) = resolveBookmark(data) else {
                needsResave = true
                continue
            }

            let normalized = resolvedURL.standardizedFileURL
            guard FileManager.default.fileExists(atPath: normalized.path),
                  !existingURLs.contains(normalized) else {
                needsResave = true
                continue
            }

            if normalized.startAccessingSecurityScopedResource() {
                activeSecurityScopedURLs.insert(normalized)
            }

            let refreshedData: Data?
            if isStale {
                refreshedData = makeBookmark(for: normalized)
                needsResave = true
            } else {
                refreshedData = data
            }

            existingURLs.insert(normalized)
            let placeholder = thumbnailService.cachedOrPlaceholderIcon(for: normalized)
            restored.append(
                ShelfItem(
                    url: normalized,
                    bookmarkData: refreshedData,
                    thumbnail: placeholder
                )
            )
        }

        items = restored
        if needsResave {
            saveBookmarks()
        }

        for item in restored {
            loadThumbnail(for: item)
        }

        if !restored.isEmpty {
            logger.info("Restored \(restored.count) item(s) from security-scoped bookmarks.")
        }
    }

    private func resolveBookmark(_ data: Data) -> (URL, Bool)? {
        var isStale = false
        if let url = try? URL(
            resolvingBookmarkData: data,
            options: .withSecurityScope,
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        ) {
            return (url, isStale)
        }

        if let url = try? URL(
            resolvingBookmarkData: data,
            options: [],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        ) {
            return (url, isStale)
        }

        return nil
    }

    private func stopAccessingIfNeeded(url: URL) {
        let normalized = url.standardizedFileURL
        if activeSecurityScopedURLs.remove(normalized) != nil {
            normalized.stopAccessingSecurityScopedResource()
        }
    }
}
