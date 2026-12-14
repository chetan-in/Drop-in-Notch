import AppKit
import Foundation

/// Represents a single file or folder reference held in the notch shelf.
struct ShelfItem: Identifiable, Equatable {
    let id: UUID
    let url: URL
    let displayName: String
    let dateAdded: Date
    var thumbnail: NSImage?

    init(
        id: UUID = UUID(),
        url: URL,
        displayName: String? = nil,
        dateAdded: Date = Date(),
        thumbnail: NSImage? = nil
    ) {
        let standardized = url.standardizedFileURL
        self.id = id
        self.url = standardized
        self.displayName = displayName ?? standardized.lastPathComponent
        self.dateAdded = dateAdded
        self.thumbnail = thumbnail
    }

    static func == (lhs: ShelfItem, rhs: ShelfItem) -> Bool {
        lhs.id == rhs.id && lhs.url == rhs.url
    }
}
